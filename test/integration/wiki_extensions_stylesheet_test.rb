# Wiki Extensions plugin for Redmine
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
require File.expand_path("../test_helper", __dir__)

# The StyleSheet action answers 200 text/css for a visible page of a project
# that uses the plugin, and one and the same 404 for everything else.
class WikiExtensionsStylesheetTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles,
    :enabled_modules, :wikis, :wiki_pages, :wiki_contents, :wiki_content_versions

  CSS = "h1 { color: rgb(200, 0, 0); }"

  # project 1 (ecookbook) is public, project 2 (onlinestore) is private and
  # has jsmith (user 2) as a member but not dlopper (user 3), project 3
  # (subproject1) has no wiki
  def setup
    [1, 2, 3].each { |id| enable_plugin(id) }
  end

  def test_visible_page_is_served_as_css
    add_stylesheet(1)
    get "/projects/ecookbook/wiki_extensions/stylesheet"
    assert_response :success
    assert_equal "text/css", response.media_type
    assert_equal CSS, response.body
  end

  def test_link_in_the_page_header_serves_the_css
    add_stylesheet(1)
    get "/projects/ecookbook/wiki"
    assert_response :success
    href = css_select("link[rel=stylesheet]").map { |l| l["href"] }.detect { |h| h.include?("wiki_extensions/stylesheet") }
    assert href, "the page header links the StyleSheet page"
    get href
    assert_response :success
    assert_equal CSS, response.body
  end

  def test_project_without_wiki_is_not_found
    assert_nil Project.find(3).wiki
    get "/projects/subproject1/wiki_extensions/stylesheet"
    assert_response :not_found
  end

  def test_missing_page_is_not_found
    get "/projects/ecookbook/wiki_extensions/stylesheet"
    assert_response :not_found
  end

  def test_missing_project_is_not_found
    get "/projects/nothing-here/wiki_extensions/stylesheet"
    assert_response :not_found
  end

  def test_private_project_answers_like_a_missing_page
    get "/projects/onlinestore/wiki_extensions/stylesheet"
    assert_response :not_found
    missing = page_body

    add_stylesheet(2)
    get "/projects/onlinestore/wiki_extensions/stylesheet"
    assert_response :not_found
    assert_equal missing, page_body

    log_user("dlopper", "foo")
    get "/projects/onlinestore/wiki_extensions/stylesheet"
    assert_response :not_found
    assert_not_includes response.body, CSS
    assert_not_includes response.body, "/projects/onlinestore/wiki_extensions/stylesheet"
  end

  def test_member_of_the_private_project_gets_the_css
    add_stylesheet(2)
    log_user("jsmith", "jsmith")
    get "/projects/onlinestore/wiki_extensions/stylesheet"
    assert_response :success
    assert_equal CSS, response.body
  end

  def test_plugin_disabled_is_not_found
    add_stylesheet(1)
    EnabledModule.where(project_id: 1, name: "wiki_extensions").delete_all
    get "/projects/ecookbook/wiki_extensions/stylesheet"
    assert_response :not_found
    assert_not_includes response.body, CSS
  end

  private

  # response body without the random names Redmine gives its forms and the random
  # CSRF token of a form that another plugin puts in the layout
  def page_body
    response.body.gsub(/name="form-\h+"/, "").gsub(/(name="authenticity_token"[^>]* value=")[^"]*/, '\1')
  end

  def enable_plugin(project_id)
    EnabledModule.find_or_create_by!(project_id: project_id, name: "wiki_extensions")
  end

  def add_stylesheet(project_id)
    page = Project.find(project_id).wiki.find_or_new_page("StyleSheet")
    page.content = WikiContent.new(text: CSS, author_id: 1)
    page.save!
  end
end
