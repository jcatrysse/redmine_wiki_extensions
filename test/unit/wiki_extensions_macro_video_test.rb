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

class WikiExtensionsMacroVideoTest < ActiveSupport::TestCase
  include ApplicationHelper
  include ActionView::Helpers::TagHelper
  include ActionDispatch::Assertions::SelectorAssertions
  include ERB::Util

  def test_video_tag_macro
    with_settings text_formatting: "textile" do
      result = textilizable("{{video_tag(https://samplelib.com/lib/preview/mp4/sample-5s.mp4, 320, 240, controls autoplay muted)}}")

      assert_select_in result, 'video[src="https://samplelib.com/lib/preview/mp4/sample-5s.mp4"]'
      assert_select_in result, 'video[width="320"]'
      assert_select_in result, 'video[height="240"]'
      assert_select_in result, "video[controls]"
      assert_select_in result, "video[autoplay]"
      assert_select_in result, "video[muted]"
    end
  end

  def test_video_tag_takes_only_the_known_options
    video = video_tag("https://example.com/a.mp4, 320, 240, LOOP playsinline muted=muted title=x data-a=b")
    assert_equal %w[height loop muted playsinline src width], video.attributes.keys.sort

    assert_equal %w[controls src], video_tag("https://example.com/a.mp4").attributes.keys.sort
    assert_equal %w[controls height src width], video_tag("https://example.com/a.mp4, 320, 240").attributes.keys.sort
  end

  def test_video_tag_takes_preload
    assert_equal "none", video_tag("https://example.com/a.mp4, 320, 240, controls preload='none'")["preload"]
    assert_equal "metadata", video_tag("https://example.com/a.mp4, 320, 240, controls preload=metadata")["preload"]
    assert_nil video_tag("https://example.com/a.mp4, 320, 240, controls preload=other")["preload"]
  end

  def test_video_tag_takes_the_address_of_a_poster
    [ "https://example.com/A.png?b=1", "/images/A.png", "/images/it's.png" ].each do |address|
      assert_equal address, video_tag("https://example.com/a.mp4, 320, 240, controls poster='#{address}'")["poster"]
    end
    [ "javascript:void(0)", "data:image/png;base64,AAAA", "" ].each do |address|
      video = video_tag("https://example.com/a.mp4, 320, 240, controls poster=#{address}")
      assert_equal %w[controls height src width], video.attributes.keys.sort, address
    end
  end

  def test_video_tag_keeps_a_quote_inside_its_attribute
    video = video_tag(%(https://example.com/a.mp4, 320" title="x, 240))
    assert_equal '320" title="x', video["width"]
    assert_nil video["title"]
  end

  def test_video_tag_takes_a_path
    assert_equal "/videos/a.mp4?t=1:30", video_tag("/videos/a.mp4?t=1:30")["src"]
    assert_equal "videos/a.mp4", video_tag("videos/a.mp4")["src"]
  end

  def test_video_tag_refuses_an_address_of_another_kind
    [ "javascript:void(0)", "JavaScript:void(0)", "java\tscript:void(0)", "data:video/mp4;base64,AAAA", "file:///a.mp4" ].each do |address|
      assert_nil video_tag(address), address
      assert_includes render_macro("video_tag(#{address})"), "the address is not allowed", address
    end
  end

  private

  def video_tag(args)
    Nokogiri::HTML5.fragment(render_macro("video_tag(#{args})")).at_css("video")
  end

  def render_macro(macro)
    with_settings(text_formatting: "common_mark", default_language: "en") { textilizable("{{#{macro}}}") }
  end
end
