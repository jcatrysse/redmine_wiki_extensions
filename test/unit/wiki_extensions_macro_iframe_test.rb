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

require File.expand_path("../test_helper", __dir__)

class WikiExtensionsMacroIframeTest < ActiveSupport::TestCase
  include ApplicationHelper
  include ActionView::Helpers::TagHelper
  include ERB::Util

  def test_iframe_macro
    frame = iframe("https://example.com/a?b=1&c=2#d, 300, 40, no")
    assert_equal({ "src" => "https://example.com/a?b=1&c=2#d", "width" => "300", "height" => "40", "scrolling" => "no",
                   "style" => "border: 0", "frameborder" => "0" }, attributes(frame).except("sandbox", "referrerpolicy"))
    assert_equal %w[100% 400pt auto], attributes(iframe("http://example.com")).values_at("width", "height", "scrolling")
  end

  def test_iframe_sends_other_hosts_no_more_than_the_origin
    assert_equal "strict-origin-when-cross-origin", iframe("https://example.com")["referrerpolicy"]
  end

  def test_iframe_has_a_sandbox_only_when_the_settings_ask_for_one
    [ nil, "0" ].each do |value|
      with_settings(plugin_redmine_wiki_extensions: { "iframe_sandbox" => value }) { assert_nil iframe("https://example.com")["sandbox"] }
    end
    with_settings(plugin_redmine_wiki_extensions: { "iframe_sandbox" => "1" }) do
      assert_equal "allow-scripts allow-same-origin allow-popups allow-forms", iframe("https://example.com")["sandbox"]
    end
  end

  def test_iframe_refuses_an_address_of_another_kind
    [ "javascript:void(0)", "javascript://example.com/%0Avoid(0)", "data:text/html;base64,AAAA", "ftp://example.com/a", "/a", "" ].each do |address|
      assert_nil iframe(address), address
      assert_includes render_macro("iframe(#{address})"), "the address is not allowed", address
    end
  end

  def test_iframe_takes_every_host_without_a_list
    [ nil, "", " \r\n" ].each do |hosts|
      with_hosts(hosts) { assert iframe("https://example.com/%zz"), hosts.inspect }
    end
  end

  def test_iframe_takes_only_the_hosts_of_the_list
    with_hosts("Reports.example.com\r\n\r\n maps.example.com \r\n") do
      [ "https://reports.example.com/a", "http://REPORTS.example.com:8080", "https://maps.example.com?a=b" ].each do |address|
        assert iframe(address), address
      end
      [ "https://example.com", "https://a.reports.example.com", "https://reports.example.com.example.org",
        "https://reports.example.com@example.org", "https://example.org/reports.example.com",
        "https://example.org#@reports.example.com", "https:///reports.example.com", "https://reports.example.com/%zz" ].each do |address|
        assert_nil iframe(address), address
      end
    end
  end

  private

  def with_hosts(hosts, &block)
    with_settings(plugin_redmine_wiki_extensions: { "iframe_hosts" => hosts }, &block)
  end

  def iframe(args)
    Nokogiri::HTML5.fragment(render_macro("iframe(#{args})")).at_css("iframe")
  end

  def attributes(node)
    node.attributes.transform_values(&:value)
  end

  def render_macro(macro)
    with_settings(text_formatting: "common_mark", default_language: "en") { textilizable("{{#{macro}}}") }
  end
end
