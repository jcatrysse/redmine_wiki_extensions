# Wiki Extensions plugin for Redmine
# Copyright (C) 2009-2024  Haruyuki Iida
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

# Controller for wiki extension actions (comments, tags, votes, emoticons).
class WikiExtensionsController < ApplicationController
  menu_item :wiki
  before_action :find_project, :find_user
  before_action :authorize, except: [ :stylesheet, :emoticon ]

  # Adds a new comment to a wiki page.
  def add_comment
    page = find_project_wiki_page
    return unless page

    comment = WikiExtensionsComment.new
    comment.wiki_page_id = page.id
    comment.user_id = @user.id
    comment.comment = params[:comment]
    notify_or_report(comment, page)
    redirect_to controller: "wiki", action: "show", project_id: @project, id: page.title
  end

  # Adds a reply to an existing comment.
  def reply_comment
    page = find_project_wiki_page
    return unless page
    parent = WikiExtensionsComment.find_by(id: params[:comment_id].to_i, wiki_page_id: page.id)
    return render_404 unless parent

    comment = WikiExtensionsComment.new
    comment.parent_id = parent.id
    comment.wiki_page_id = page.id
    comment.user_id = @user.id
    comment.comment = params[:reply]
    notify_or_report(comment, page)
    redirect_to controller: "wiki", action: "show", project_id: @project, id: page.title
  end

  # Displays wiki pages that have the specified tag.
  def tag
    tag_id = params[:tag_id].to_i
    @tag = WikiExtensionsTag.find_by(id: tag_id, project_id: @project.id)
    render_404 unless @tag
  end

  # Redirects to the wiki page configured for the specified menu item.
  def forward_wiki_page
    menu_id = params[:menu_id].to_i
    # only the five configurable tabs, and never create a row from the URL
    menu = WikiExtensionsMenu.find_by(project_id: @project.id, menu_no: menu_id) if (1..5).cover?(menu_id)
    return render_404 unless menu && menu.enabled && menu.page_name.present?

    redirect_to controller: "wiki", action: "show", project_id: @project, id: menu.page_name
  end

  # Deletes a comment; only admin or the comment author may delete.
  def destroy_comment
    comment = find_project_comment
    return unless comment
    unless User.current.admin or User.current.id == comment.user.id
      render_403
      return false
    end

    page = WikiPage.find(comment.wiki_page_id)
    comment.destroy
    redirect_to controller: "wiki", action: "show", project_id: @project, id: page.title
  end

  # Updates a comment's text; only admin or the comment author may edit.
  def update_comment
    comment = find_project_comment
    return unless comment
    unless User.current.admin or User.current.id == comment.user.id
      render_403
      return false
    end

    page = WikiPage.find(comment.wiki_page_id)
    comment.comment = params[:comment]
    comment.save
    redirect_to controller: "wiki", action: "show", project_id: @project, id: page.title
  end

  # Records a vote (once per session) and renders the updated count inline.
  def vote
    target_class_name = params[:target_class_name]
    target_id = params[:target_id].to_i
    key = params[:key]
    return render_404 if target_class_name.blank? || key.blank?

    vote = WikiExtensionsVote.find_or_create(target_class_name, target_id, key)
    session[:wiki_extension_voted] = Hash.new unless session[:wiki_extension_voted]
    # string keys: a JSON session store (Redmine 7) turns integer keys into strings
    unless session[:wiki_extension_voted][vote.id.to_s]
      vote.countup
      vote.save!
      session[:wiki_extension_voted][vote.id.to_s] = 1
    end

    render plain: " #{vote.count}"
  end

  # Serves the wiki page named "StyleSheet" as CSS content. A project without
  # the plugin or a wiki, a missing page and a page the user may not see all
  # answer the same 404, so the response does not tell them apart.
  def stylesheet
    stylesheet = @project.wiki&.find_page("StyleSheet") if WikiExtensionsUtil.is_enabled?(@project)
    return render_404 unless stylesheet&.visible?

    render plain: stylesheet.content.text, content_type: "text/css"
  end

  # Serves an emoticon PNG from the plugin's assets directory. Only a regular
  # file that resolves inside that directory is served, anything else is 404.
  def emoticon
    icon_name = params[:icon_name].to_s
    icon_name += ".#{params[:format]}" if params[:format].present?
    icon_path = emoticon_file(icon_name)
    return render_404 unless icon_path

    send_file icon_path, type: "image/png", disposition: "inline"
  end

  private

  # Directory that holds the emoticon images.
  def emoticon_directory
    File.expand_path("../../assets/images", __dir__)
  end

  # Returns the real path of the named file when it is a plain file name of a
  # regular file inside {#emoticon_directory}, or nil.
  def emoticon_file(icon_name)
    return nil unless icon_name.match?(/\A[\w\-]+(\.[\w\-]+)*\z/)

    directory = File.realpath(emoticon_directory)
    path = File.realpath(File.join(directory, icon_name))
    return nil unless path.start_with?(directory + File::SEPARATOR) && File.file?(path)

    path
  rescue SystemCallError, ArgumentError
    nil
  end

  def find_project
    # @project variable must be set before calling the authorize filter
    @project = Project.find(params[:id]) if params[:id].present?
  end

  def find_user
    @user = User.current
  end

  # Saves the comment and notifies the page's watchers, or shows why it was
  # not saved (an empty comment).
  def notify_or_report(comment, page)
    if comment.save
      # Send email-notification to watchers of wiki page
      WikiExtensionsCommentsMailer.deliver_wiki_commented(comment, page) if Setting.notified_events.include? "wiki_comment_added"
    else
      flash[:error] = comment.errors.full_messages.join(", ")
    end
  end

  # Returns the visible page of this project's wiki named by params[:wiki_page_id],
  # or renders 404/403 and returns false.
  def find_project_wiki_page
    page = @project.wiki && @project.wiki.pages.find_by(id: params[:wiki_page_id].to_i)
    if page.nil?
      render_404
    elsif !page.visible?
      render_403
    else
      page
    end
  end

  # Returns the comment named by params[:comment_id] when it belongs to a page
  # of this project's wiki, or renders 404 and returns false.
  def find_project_comment
    comment = WikiExtensionsComment.find_by(id: params[:comment_id].to_i)
    if comment && comment.wiki_page && comment.wiki_page.wiki.project_id == @project.id
      comment
    else
      render_404
    end
  end
end
