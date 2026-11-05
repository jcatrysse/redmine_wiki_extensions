# Wiki Extensions plugin for Redmine
# Copyright (C) 2009-2010  Haruyuki Iida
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

require File.dirname(__FILE__) + "/../test_helper"

begin
  require "prism"
rescue LoadError
  nil
end

# Ruby 3.4 warns and a later Ruby raises FrozenError when a plain string
# literal is mutated. Fails when a local or instance variable is assigned a
# plain string literal and then changed in place in the same file.
class WikiExtensionsFrozenLiteralTest < ActiveSupport::TestCase
  MUTATORS = %i[<< concat gsub! sub! insert prepend replace force_encoding].freeze

  def test_no_mutated_string_literals_in_plugin_code
    skip "Prism is not available" unless defined?(Prism)
    plugin_root = File.expand_path("../../..", __FILE__)
    offenders = []
    Dir[File.join(plugin_root, "{lib,app}/**/*.rb"), File.join(plugin_root, "init.rb")].sort.each do |file|
      offenders.concat(mutated_literals(file).map { |line| "#{file.sub(plugin_root + "/", "")}:#{line}" })
    end
    assert_empty offenders, "String literal mutated in place (use +\"\" or String.new):\n#{offenders.join("\n")}"
  end

  private

  def mutated_literals(file)
    literal_names = []
    mutations = []
    walk = lambda do |node|
      case node
      when Prism::LocalVariableWriteNode, Prism::InstanceVariableWriteNode
        literal_names << node.name if node.value.is_a?(Prism::StringNode)
      when Prism::CallNode
        if MUTATORS.include?(node.name) && node.receiver.respond_to?(:name)
          mutations << [node.receiver.name, node.location.start_line]
        end
      end
      node.compact_child_nodes.each { |child| walk.call(child) }
    end
    walk.call(Prism.parse(File.read(file)).value)
    mutations.select { |name, _| literal_names.include?(name) }.map(&:last).uniq
  end
end
