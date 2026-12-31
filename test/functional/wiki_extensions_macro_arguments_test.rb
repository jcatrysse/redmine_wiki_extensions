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

class WikiExtensionsMacroArgumentsTest < ActionController::TestCase
  tests WikiController
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules,
    :wikis, :wiki_pages, :wiki_contents, :wiki_content_versions, :attachments

  def setup
    EnabledModule.create!(project_id: 1, name: "wiki_extensions")
    @page = Project.find(1).wiki.find_or_new_page("macro_arguments")
    @page.content = WikiContent.new(text: "test", author_id: 1)
    @page.save!
    @request.session[:user_id] = 1
  end

  def show(text)
    @page.content.text = text
    @page.content.save!
    get :show, params: { project_id: 1, id: @page.title }
    assert_response :success
  end

  def test_footnote_shows_its_word_and_description_as_text
    show(%(A{{fn(<i>word</i>, a "quoted" <i>description</i>)}}\n))
    assert_select "div.wiki i", 0
    assert_select "a.wiki_extensions_fn[title=?]", 'a "quoted" <i>description</i>'
    assert_select "div.wiki_extensions_fnlist li", text: '*1 <i>word</i>:a "quoted" <i>description</i>'
  end

  def test_iframe_keeps_a_quote_inside_its_attribute
    show(%({{iframe(https://example.com/x, 100" title="x, 50" title="x, no" title="x)}}))
    assert_select "iframe[src=?]", "https://example.com/x"
    assert_select "iframe[title]", 0
  end

  def test_video_tag_plays_an_attachment
    attachment = Attachment.create!(container: @page, file: mock_file_with_options(original_filename: "a.mp4"), author_id: 1)
    show("{{video_tag(#{attachment.id}, 320, 240, controls muted)}}")
    assert_select "video[controls][muted][width=?][height=?][src=?]", "320", "240", "/attachments/download/#{attachment.id}/a.mp4"
  end
end
