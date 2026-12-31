# Wiki Extensions plugin for Redmine
# Copyright (C) 2009-2013  Haruyuki Iida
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

module WikiExtensionsVideoMacro
  Redmine::WikiFormatting::Macros.register do
    desc "Embed video content directly into a webpage \n" +
         "with the video html tag \n\n" +
         " {{video_tag(source)}}" + "\n" +
         " {{video_tag(source, [width, height])}}" + "\n" +
         " {{video_tag(source, [width, height, controls autoplay muted loop playsinline])}}\n\n" +
         "   Parameters:\n" +
         "     source string: id of attachment or http link (required)\n" +
         "     width int: sets the widht dimensions of the video player\n" +
         "     height int: sets the height dimensions\n" +
         "     parm string: any of controls, autoplay, muted, loop and playsinline, controls is set by default\n\n" +
         "   Examples:\n" +
         "      {{video_tag(20)}}\n" +
         "      ...video empeded tag to the attachment nr 20 with a control pannel, max dimensions widht/resolution \n" +
         "      {{video_tag(https://samplelib.com/lib/preview/mp4/sample-5s.mp4, 320, 240, controls autoplay muted)}}\n" +
         "      ...video empeded from a http link, dimension 320x240, with control pannel in autoplay mode and muted"
    macro :video_tag do |_obj, args|
      return nil if args.empty?

      attachment = Attachment.find_by(id: args[0].strip)
      source = !attachment ? args[0].strip : url_for(controller: "attachments", action: "download", id: attachment.id, filename: attachment.filename)
      raise l(:error_wikiextensions_address_not_allowed) unless WikiExtensionsUtil.web_address?(source)

      options = args.length >= 4 ? args[3].downcase.split.map { |option| option.split("=").first } : %w[controls]
      options &= %w[autoplay loop muted controls playsinline]

      content_tag(:video, "", { src: source, width: args[1]&.strip, height: args[2]&.strip }.merge(options.index_with(true)))
    end
  end
end
