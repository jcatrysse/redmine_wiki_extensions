# Wiki Extensions plugin for Redmine
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
require File.expand_path("../test_helper", __dir__)

# On an old version of a page (/wiki/Page/3) the links of the macros go to the
# current version of the other page, that may not have a version 3.
class WikiExtensionsPageLinksTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles,
    :enabled_modules, :wikis, :wiki_pages, :wiki_contents, :wiki_content_versions

  def setup
    EnabledModule.find_or_create_by!(project_id: 1, name: "wiki_extensions")
    @wiki = Project.find(1).wiki
    @target = add_page("Target_page", "target")
  end

  def test_recent
    assert_links_to_current_version("{{recent}}", ".wiki_extensions_recent")
  end

  def test_popularity
    WikiExtensionsCount.create!(project_id: 1, page_id: @target.id, date: Date.current, count: 1)
    assert_links_to_current_version("{{popularity}}", ".wikiext-popularity")
  end

  def test_wiki
    assert_links_to_current_version("{{wiki(ecookbook, Target_page)}}", ".wiki-page")
  end

  def test_taggedpages
    WikiExtensionsTagRelation.create!(wiki_page_id: @target.id,
      tag: WikiExtensionsTag.create!(project_id: 1, name: "linked"))
    assert_links_to_current_version("{{taggedpages(linked)}}", ".wikiext-taggedpages")
  end

  def test_new_page
    log_user("admin", "admin")
    show_old_version("{{new_page}}")
    assert_equal "/projects/ecookbook/wiki/wiki_extensions_dummy_title__",
      response.body[/var new_page_url = '([^']*)'/, 1]
  end

  private

  def add_page(title, *texts)
    page = WikiPage.new(wiki: @wiki, title: title)
    texts.each do |text|
      content = page.content || WikiContent.new(page: page)
      content.text = text
      content.author = User.find(2)
      page.save_with_content(content) || flunk(page.errors.full_messages.to_sentence)
      page.reload
    end
    page
  end

  # Version 3 has the macro, version 4 is the current one
  def show_old_version(macro)
    page = add_page("Macro_page", "one", "two", macro, "four")
    get "/projects/ecookbook/wiki/Macro_page/3"
    assert_response :success
    assert_equal 4, page.content.version
  end

  def assert_links_to_current_version(macro, list)
    show_old_version(macro)
    assert_select "#{list} a[href^='/projects/ecookbook/wiki/Target_page']" do |links|
      assert_equal [ "/projects/ecookbook/wiki/Target_page" ], links.pluck("href")
      get links.first["href"]
      assert_response :success
    end
  end
end
