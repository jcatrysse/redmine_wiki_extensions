# Wiki Extensions plugin for Redmine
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

# The emoticon action serves only the plugin's own image files, whatever the
# request path decodes to.
class WikiExtensionsEmoticonTest < Redmine::IntegrationTest
  fixtures :users

  def test_real_emoticon_is_served
    get "/wiki_extentions/emoticon/smile.png"
    assert_response :success
    assert_equal "image/png", response.media_type
    assert_equal File.binread(File.expand_path("../../assets/images/smile.png", __dir__)), response.body
  end

  def test_missing_emoticon_is_404
    get "/wiki_extentions/emoticon/nothing.png"
    assert_response 404
  end

  def test_encoded_traversal_is_404
    [
      "/wiki_extentions/emoticon/%2E%2E%2F%2E%2E%2Finit%2Erb",
      "/wiki_extentions/emoticon/%2E%2E%2F%2E%2E%2Finit.rb",
      "/wiki_extentions/emoticon/%2E%2E%2F%2E%2E%2F%2E%2E%2F%2E%2E%2Fconfig%2Fdatabase%2Eyml",
      "/wiki_extentions/emoticon/%2E%2E%5C%2E%2E%5Cinit%2Erb",
      "/wiki_extentions/emoticon/%252E%252E%252F%252E%252E%252Finit%252Erb",
      "/wiki_extentions/emoticon/%2Fetc%2Fpasswd",
      "/wiki_extentions/emoticon/%2E%2E%2Fimages%2Fsmile%2Epng%00",
      "/wiki_extentions/emoticon/%2E%2E",
      "/wiki_extentions/emoticon/%2E"
    ].each do |path|
      get path
      assert_response 404, "#{path} must not be served"
    end
  end

  def test_plain_traversal_is_not_served
    get "/wiki_extentions/emoticon/../../init.rb"
    assert_not_equal 200, response.status
    assert_not_includes response.body.to_s, "Redmine::Plugin.register"
  end
end
