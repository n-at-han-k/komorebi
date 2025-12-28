# frozen_string_literal: true

#
#  Copyright (C) 2016-2017 @christianloopp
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

require 'gtk3'
require 'clutter'
require 'clutter-gtk'
require 'gio2'
require 'gdk_pixbuf2'
require 'pango'

require_relative 'komorebi/utilities'
require_relative 'komorebi/on_screen'
require_relative 'komorebi/on_screen/responsive_grid'
require_relative 'komorebi/on_screen/row_label'
require_relative 'komorebi/on_screen/info_window'
require_relative 'komorebi/on_screen/bubble_menu_item'
require_relative 'komorebi/on_screen/bubble_menu'
require_relative 'komorebi/on_screen/icon'
require_relative 'komorebi/on_screen/desktop_icons'
require_relative 'komorebi/on_screen/thumbnail'
require_relative 'komorebi/on_screen/wallpapers_selector'
require_relative 'komorebi/on_screen/date_time_box'
require_relative 'komorebi/on_screen/asset_actor'
require_relative 'komorebi/on_screen/preferences_window'
require_relative 'komorebi/on_screen/background_window'

module Komorebi
  VERSION = '2.1'
  VERSION_NAME = 'Summit'

  class << self
    attr_accessor :background_windows

    def check_desktop_compatible?
      # We're not supporting Wayland at the moment due to some restrictions
      xdg_session = ENV['XDG_SESSION_DESKTOP'] || ''
      !xdg_session.include?('wayland')
    end

    def main(args)
      puts 'Welcome to Komorebi'

      if args.include?('--version') || args.include?('version')
        puts "Version: #{VERSION} - #{VERSION_NAME}"
        puts 'Created by: @christianloopp'
        puts
        return
      end

      unless check_desktop_compatible?
        puts '[ERROR]: Wayland detected. Not supported (yet) :('
        puts "[INFO]: Contribute to Komorebi and add the support! <3"
        return
      end

      # Initialize GTK and Clutter
      ClutterGtk.init(args)
      Gtk.init(args)

      Utilities.read_configuration_file

      if OnScreen.enable_video_wallpapers
        puts '[INFO]: loading Gst'
        require 'gstreamer'
        require 'clutter-gstreamer'
        Gst.init(args)
      end

      Gtk::Settings.default.gtk_application_prefer_dark_theme = true

      screen = Gdk::Screen.default
      monitor_count = screen.n_monitors

      OnScreen.initialize_clipboard(screen)
      Utilities.read_wallpaper_file

      @background_windows = Array.new(monitor_count) do |i|
        OnScreen::BackgroundWindow.new(i)
      end

      main_settings = Gtk::Settings.default
      main_settings.gtk_xft_antialias = 1
      main_settings.gtk_xft_rgba = 'none'
      main_settings.gtk_xft_hintstyle = 'slight'

      @background_windows.each(&:fade_in)

      Clutter.main
    end
  end
end
