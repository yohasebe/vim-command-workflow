#!/usr/bin/env ruby
# frozen_string_literal: true

# Build workflow/compiled/<locale>.json, the lists Alfred shows, from data/.
#
#   ruby scripts/compile.rb
#
# Needs Neovim: its help index tells where each command is documented.

require "cgi"
require "fileutils"
require "json"

module VimCommands
  ROOT = File.expand_path("..", __dir__)
  HELP_URL = "https://neovim.io/doc/user/"
  Command = Struct.new(:id, :category, :name, :keys, :send, :mode, :help, :en, :ja)

  # Scripts written without spaces between words, where Alfred finds no word starts.
  UNSPACED = /[\p{Han}々〆ー]+|\p{Hiragana}+|[\p{Katakana}ー]+|\p{Thai}+|\p{Khmer}+|\p{Myanmar}+/.freeze

  module_function

  def rows(name)
    File.readlines(File.join(ROOT, "data", name), encoding: "UTF-8").map(&:chomp)
        .reject { |l| l.empty? || l.start_with?("# ") || l == "#" }
        .map { |l| l.split(/ {2,}/).map { |c| c == "_" ? nil : c } }
  end

  def commands
    rows("commands.txt").map do |id, keys, send, mode, help, en, ja|
      category, name = id.split(".", 2)
      first = keys.split(" or ").first
      Command.new(id, category, name, keys, send || derive_send(first, mode), mode,
                  help || derive_help(first, mode), en, ja)
    end
  end

  # "none" when there is nothing to type.
  def derive_send(keys, mode)
    return keys if mode == "t"

    command = keys.start_with?(":")
    keys = keys.gsub(/\[\w+\]/, "") if command
    typed = keys.sub(/\{\w+\}.*\z/m, "")
    command && typed == keys ? "#{typed}<CR>" : typed
  end

  def derive_help(keys, mode)
    return keys.sub(/\A(:\S+).*/, '\1').gsub(/[\[\]]/, "").sub(/(?<=\w)!\z/, "") if keys =~ /\A:[a-zA-Z]/

    tag = keys.sub(/\{\w+\}.*\z/, "").gsub(/<C-(.)>(?=(.?))/) { "CTRL-#{$1.upcase}#{"_" unless $2.empty?}" }
    { "i" => "i_", "x" => "v_" }.fetch(mode, "") + tag
  end

  # What is shown and copied: <C-w>s becomes Ctrl+w s.
  def display(keys)
    keys.gsub(/<C-(.)>(?=(.?))/) { "Ctrl+#{$1}#{" " unless ["", " "].include?($2)}" }
        .gsub("<Esc>", "Esc").gsub("<CR>", "Enter").gsub("<Tab>", "Tab")
  end

  def help_index
    path = IO.popen(["nvim", "--clean", "--headless", "+lua io.write(vim.env.VIMRUNTIME)", "+qa"], err: File::NULL, &:read)
    File.readlines(File.join(path, "doc/tags"), encoding: "UTF-8").to_h { |l| l.split("\t").first(2) }
  end

  def help_url(tag, index)
    file = index[tag] or return nil
    "#{HELP_URL}#{file.delete_suffix(".txt")}/##{CGI.escape(tag).gsub("+", "%20")}"
  end

  def plain(text)
    text = CGI.unescapeHTML(text.gsub(/<[^>]+>/, "")).gsub(/[[:space:]]+/, " ").strip
    text[0..0].upcase + text[1..].to_s
  end

  # Every place a word can start in unspaced text, so that a search for the
  # middle of a sentence finds it.
  def word_starts(text)
    text.scan(UNSPACED).flat_map { |run| (0...run.length).map { |i| run[i..] } }.uniq
  end

  def items(locale, english, commands, categories, index)
    ja = locale["lang"] == "ja"
    commands.map do |c|
      icon, category_en, category_ja, section = categories.fetch(c.category)
      section ||= c.category
      en = plain(c.en || english.dig(section, "commands", c.name) || raise("no description: #{c.id}"))
      own = ja ? c.ja : nil
      translated = locale.dig(section, "commands", c.name) unless c.en && !ja
      title = plain(own || translated || en)
      category_en ||= english.dig(c.category, "title")
      category = (ja ? category_ja : nil) || (locale.dig(section, "title") if section == c.category) || category_en
      keys = display(c.keys)
      url = help_url(c.help, index)
      words = [title, en, category, category_en].uniq
      {
        "uid" => c.id,
        "title" => title,
        "subtitle" => "#{keys}  –  #{category}",
        "arg" => keys,
        "icon" => { "path" => "img/#{icon}.png" },
        "match" => [keys, c.keys, keys.delete("[]:"), *words, *words.flat_map { |w| word_starts(w) }].uniq.join(" "),
        "text" => { "copy" => keys, "largetype" => "#{title}\n\n#{keys}" },
        "quicklookurl" => url,
        "variables" => { "send" => c.send == "none" ? "" : c.send, "mode" => c.mode, "keys" => keys,
                         "desc" => title, "help" => url }
      }
    end
  end

  def compile
    commands = self.commands
    index = help_index
    missing = commands.reject { |c| index[c.help] }
    abort "no help for:\n#{missing.map { |c| "  #{c.id} #{c.help}" }.join("\n")}" unless missing.empty?

    categories = rows("categories.txt").to_h { |id, *rest| [id, rest] }
    out = File.join(ROOT, "workflow/compiled")
    FileUtils.rm_rf(out)
    FileUtils.mkdir_p(out)
    locales = Dir[File.join(ROOT, "data/locales/*.json")].sort.to_h { |f| [File.basename(f, ".json"), JSON.parse(File.read(f, encoding: "UTF-8"))] }
    locales.each do |name, locale|
      list = items(locale, locales.fetch("en_us"), commands, categories, index)
      File.write(File.join(out, "#{name}.json"), JSON.generate("items" => list))
    end
    puts "#{commands.length} commands, #{locales.length} locales"
  end
end

VimCommands.compile if $PROGRAM_NAME == __FILE__
