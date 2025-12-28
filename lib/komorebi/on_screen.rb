# frozen_string_literal: true

#
#  Copyright (C) 2017-2018 @christianloopp
#
#  This program is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 3 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

module Komorebi
  module OnScreen
    class << self
      # Global - Name of active wallpaper
      attr_accessor :wallpaper_name

      # Global - 24 hr time
      attr_accessor :time_twenty_four

      # Global - Show desktop Icons
      attr_accessor :show_desktop_icons

      # Global - Enable Video Wallpapers
      attr_accessor :enable_video_wallpapers

      # Global - Whether we can open preferences window
      attr_accessor :can_open_preferences

      # Global - Clipboard
      attr_accessor :clipboard

      # Global - Thumbnails list
      attr_accessor :thumbnails_list

      # Global - Info window
      attr_accessor :info_window

      def initialize_clipboard(screen)
        @clipboard = Gtk::Clipboard.get_for_display(screen.display, Gdk::Selection::CLIPBOARD)
        @can_open_preferences = true
        @thumbnails_list = []
      end
    end
  end
end
