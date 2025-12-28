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

module Komorebi
  module OnScreen
    class PreferencesWindow < Gtk::Window
      NOTEBOOK_CSS = <<~CSS
        * {
          background: none;
          background-color: rgba(0, 0, 0, 0.60);
          box-shadow: none;
          color: white;
          border-width: 0;
        }
        .notebook.header {
          background-color: rgb(0,0,0);
        }
        .notebook notebook:focus tab {
          background: none;
          border-width: 0;
          border-radius: 0px;
          border-color: transparent;
          border-image-width: 0;
          border-image: none;
          background-color: red;
        }
      CSS

      HEADER_CSS = <<~CSS
        * {
          background: rgba(0, 0, 0, 0.7);
          background-color: rgb(0, 0, 0);
          box-shadow: none;
          color: white;
          border-width: 0px;
          box-shadow: none;
          border-image: none;
          border: none;
        }
      CSS

      INFO_BAR_CSS = <<~CSS
        * {
          background: #f44336;
          background-color: #f44336;
          box-shadow: none;
          color: white;
          border-width: 0px;
          box-shadow: none;
          border-image: none;
          border: none;
        }
      CSS

      def initialize(selected_tab = 'preferences')
        super()

        # Custom headerbar
        @header_bar = Gtk::HeaderBar.new
        @hide_button = Gtk::Button.new(label: 'Hide')
        @quit_button = Gtk::Button.new(label: 'Quit Komorebi')

        # Contains two pages (Preferences and Wallpapers)
        @notebook = Gtk::Notebook.new

        # Contains preferences page widgets
        @preferences_page = Gtk::Box.new(:vertical, 5)
        @about_grid = Gtk::Grid.new
        @title_box = Gtk::Box.new(:vertical, 5)
        @title_label = Gtk::Label.new
        @about_label = Gtk::Label.new

        @twenty_four_hours_button = Gtk::CheckButton.new(label: 'Use 24-hour time')
        @show_desktop_icons_button = Gtk::CheckButton.new(label: 'Show desktop icons')
        @enable_video_wallpapers_button = Gtk::CheckButton.new(
          label: 'Enable Video Wallpapers (Restarting Komorebi is required)'
        )

        @bottom_preferences_box = Gtk::Box.new(:horizontal, 10)
        @donate_button = Gtk::Button.new(label: 'Donate')
        @report_button = Gtk::Button.new(label: 'Report an issue')

        # Contains wallpapers page widgets
        @wallpapers_page = Gtk::Box.new(:vertical, 10)
        @info_bar = Gtk::InfoBar.new
        @wallpapers_selector = WallpapersSelector.new
        @bottom_wallpapers_box = Gtk::Box.new(:horizontal, 10)
        @current_wallpaper_label = Gtk::Label.new

        # Triggered when pointer leaves window
        @can_destroy = false

        self.title = ''
        set_size_request(760, 500)
        self.resizable = false
        self.window_position = :center
        set_titlebar(@header_bar)
        Utilities.apply_css([@notebook], NOTEBOOK_CSS)
        Utilities.apply_css([@info_bar], INFO_BAR_CSS)
        Utilities.apply_css([@header_bar, @hide_button, @quit_button, @donate_button, @report_button], HEADER_CSS)
        Utilities.add_alpha([self])

        # Setup Widgets
        @title_label.markup = "<span font='Lato Light 30px' color='white'>Komorebi</span>"
        @about_label.markup = "<span font='Lato Light 15px' color='white'>by @christianloopp</span>"

        @twenty_four_hours_button.active = OnScreen.time_twenty_four
        @show_desktop_icons_button.active = OnScreen.show_desktop_icons
        @enable_video_wallpapers_button.active = OnScreen.enable_video_wallpapers

        set_wallpaper_name_label

        # Properties
        @hide_button.margin_top = 6
        @hide_button.margin_start = 6
        @hide_button.halign = :start

        @quit_button.margin_top = 6
        @quit_button.margin_end = 6

        @notebook.expand = true

        @preferences_page.margin = 20
        @preferences_page.halign = :center
        @preferences_page.margin_bottom = 10

        @about_grid.halign = :center
        @about_grid.margin_bottom = 30
        @about_grid.column_spacing = 0
        @about_grid.row_spacing = 0

        @title_box.margin_top = 15
        @title_box.margin_start = 10
        @title_label.halign = :start

        @bottom_preferences_box.margin_top = 10

        @donate_button.valign = :center
        @report_button.valign = :center

        @info_bar.message_type = :warning
        @info_bar.show_close_button = false

        @current_wallpaper_label.selectable = true

        @bottom_wallpapers_box.margin = 25
        @bottom_wallpapers_box.margin_top = 10

        # Signals
        signal_connect('destroy') { OnScreen.can_open_preferences = true }

        @hide_button.signal_connect('released') { destroy }

        @quit_button.signal_connect('released') do
          puts 'Quitting Komorebi. Good bye :)'
          Clutter.main_quit
        end

        @donate_button.signal_connect('released') do
          puts 'Thank you <3'
          Gio::AppInfo.launch_default_for_uri('https://goo.gl/Yr1RQe', nil)
          destroy
        end

        @report_button.signal_connect('released') do
          Gio::AppInfo.launch_default_for_uri('https://goo.gl/aaJgN7', nil)
          destroy
        end

        @twenty_four_hours_button.signal_connect('toggled') do
          OnScreen.time_twenty_four = @twenty_four_hours_button.active?
          Utilities.update_configuration_file
        end

        @show_desktop_icons_button.signal_connect('toggled') do
          OnScreen.show_desktop_icons = @show_desktop_icons_button.active?
          Utilities.update_configuration_file

          Komorebi.background_windows&.each do |background_window|
            if OnScreen.show_desktop_icons
              background_window.desktop_icons&.fade_in
            else
              background_window.desktop_icons&.fade_out
            end
          end
        end

        @enable_video_wallpapers_button.signal_connect('toggled') do
          OnScreen.enable_video_wallpapers = @enable_video_wallpapers_button.active?
          Utilities.update_configuration_file
        end

        @wallpapers_selector.signal_connect('wallpaper-changed') { set_wallpaper_name_label }

        # Add Widgets
        @header_bar.add(@hide_button)
        @header_bar.pack_end(@quit_button)

        @title_box.add(@title_label)
        @title_box.add(@about_label)

        @about_grid.attach(Gtk::Image.new(file: '/System/Resources/Komorebi/komorebi.svg'), 0, 0, 1, 1)
        @about_grid.attach(@title_box, 1, 0, 1, 1)

        @bottom_preferences_box.pack_start(@donate_button)
        @bottom_preferences_box.pack_end(@report_button)

        @preferences_page.add(@about_grid)
        @preferences_page.add(@twenty_four_hours_button)
        @preferences_page.add(@show_desktop_icons_button)
        @preferences_page.add(@enable_video_wallpapers_button)
        @preferences_page.pack_end(@bottom_preferences_box)

        @bottom_wallpapers_box.add(Gtk::Image.new(file: '/System/Resources/Komorebi/info.svg'))
        @bottom_wallpapers_box.add(@current_wallpaper_label)

        unless Utilities.can_play_videos?
          @info_bar.content_area.add(
            Gtk::Label.new("gstreamer1.0-libav is missing. You won't be able to set video wallpapers without it.")
          )
          @wallpapers_page.add(@info_bar)
        end

        @wallpapers_page.add(@wallpapers_selector)
        @wallpapers_page.add(@bottom_wallpapers_box)

        if selected_tab == 'wallpapers'
          @notebook.append_page(@wallpapers_page, Gtk::Label.new('Wallpapers'))
          @notebook.append_page(@preferences_page, Gtk::Label.new('Preferences'))
        else
          @notebook.append_page(@preferences_page, Gtk::Label.new('Preferences'))
          @notebook.append_page(@wallpapers_page, Gtk::Label.new('Wallpapers'))
        end

        @notebook.child_set_property(@preferences_page, 'tab-expand', true)
        @notebook.child_set_property(@wallpapers_page, 'tab-expand', true)

        add(@notebook)

        show_all
      end

      # Shows the window
      def fade_in
        show_all
      end

      private

      # Changes the wallpaper name label
      def set_wallpaper_name_label
        pretty_name = Utilities.beautify_wallpaper_name(OnScreen.wallpaper_name)
        @current_wallpaper_label.markup = "<span font='Lato Light 15px' color='#bebebee6'>#{pretty_name}</span>"
      end
    end
  end
end
