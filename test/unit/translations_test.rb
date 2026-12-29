# frozen_string_literal: true

# Wiki Extensions plugin for Redmine
# Copyright (C) 2009-2019  Haruyuki Iida
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

require File.expand_path("../test_helper", __dir__)

# The texts of the languages that are kept complete
class TranslationsTest < ActiveSupport::TestCase
  # Words that are not the term of Redmine, or not the term the other texts use
  OTHER_WORDS = { "nl" => /\bje\b|reactie/i }.freeze
  LANGUAGES = %w[nl fr de es].freeze
  TEXTS = {
    "fr" => {
      "permission_add_wiki_comment" => "Ajouter des commentaires au wiki",
      "permission_delete_wiki_comments" => "Supprimer les commentaires du wiki",
      "permission_edit_wiki_comments" => "Modifier les commentaires du wiki",
      "permission_wiki_extensions_settings" => "Gérer les extensions du wiki"
    },
    "de" => {
      "wiki_extensions_vote" => "abstimmen"
    },
    "es" => {
      "permission_add_wiki_comment" => "Añadir comentarios a la wiki",
      "permission_delete_wiki_comments" => "Borrar comentarios de la wiki",
      "permission_edit_wiki_comments" => "Editar comentarios de la wiki",
      "permission_wiki_extensions_settings" => "Administrar las extensiones de la wiki"
    }
  }.freeze

  TEXTS.each do |locale, texts|
    define_method("test_#{locale}_texts_are_translated") do
      texts.each { |key, text| assert_equal text, ::I18n.t(key, locale: locale), key }
    end
  end

  def test_the_languages_have_every_english_text_with_its_interpolations
    wrong = LANGUAGES.index_with { |locale| differences(texts("en"), texts(locale)) }
    assert_equal({}, wrong.reject { |_, keys| keys.empty? })
  end

  def test_the_module_and_its_permissions_have_a_text
    permissions = Redmine::AccessControl.permissions.select { |permission| permission.project_module == :wiki_extensions }
    keys = permissions.map { |permission| "permission_#{permission.name}" } + %w[project_module_wiki_extensions]
    assert_empty keys - texts("en").keys
  end

  OTHER_WORDS.each do |locale, words|
    define_method("test_#{locale}_uses_one_word_for_every_term") do
      assert_empty(texts(locale).select { |_, text| text.match?(words) })
    end
  end

  private

  # Every text of this plugin in one language: { 'label_x' => 'X', 'label_y.one' => 'Y' }
  def texts(locale)
    flatten(YAML.load_file(File.expand_path("../../config/locales/#{locale}.yml", __dir__))[locale])
  end

  def differences(english, translated)
    english.reject { |key, text| translated.key?(key) && names(text) == names(translated[key]) }.keys
  end

  def names(text) = text.scan(/%\{\w+\}/).uniq.sort

  def flatten(tree, prefix = nil)
    tree.each_with_object({}) do |(key, value), all|
      path = [ prefix, key ].compact.join(".")
      value.is_a?(Hash) ? all.merge!(flatten(value, path)) : all[path] = value.to_s
    end
  end
end
