# frozen_string_literal: true

#
#  Copyright (C) 2015-2016 @christianloopp
#
#  This program is free software: you can redistribute it and/or modify it
#  under the terms of the GNU Lesser General Public License version 3, as published
#  by the Free Software Foundation.
#
#  This program is distributed in the hope that it will be useful, but
#  WITHOUT ANY WARRANTY; without even the implied warranties of
#  MERCHANTABILITY, SATISFACTORY QUALITY, or FITNESS FOR A PARTICULAR
#  PURPOSE.  See the GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License along
#  with this program.  If not, see <http://www.gnu.org/licenses/>

module Komorebi
  module OnScreen
    module MenuType
      DESKTOP = 0
      ICON = 1
    end

    class BubbleMenu < Clutter::Actor
      def initialize(parent)
        super()

        @parent = parent
        @icon = nil
        @menu_type = nil

        # Horizontal Box Layout
        @horizontal_box_layout = Clutter::BoxLayout.new
        @horizontal_box_layout.orientation = Clutter::Orientation::VERTICAL
        @horizontal_box_layout.spacing = 5

        # Properties
        self.opacity = 0
        self.layout_manager = @horizontal_box_layout
        self.margin_top = 5
        self.margin_right = 5
        self.margin_left = 20
        self.margin_bottom = 5

        # Desktop items
        @new_folder_menu_item = BubbleMenuItem.new('New Folder')
        @refresh_menu_item = BubbleMenuItem.new('Refresh Wallpaper')
        @paste_menu_item = BubbleMenuItem.new('Paste')
        @change_wallpaper_menu_item = BubbleMenuItem.new('Change Wallpaper')
        @preferences_menu_item = BubbleMenuItem.new('Desktop Preferences')

        # Icon items
        @move_to_trash_menu_item = BubbleMenuItem.new('Move to Trash')
        @copy_menu_item = BubbleMenuItem.new('Copy Path')
        @make_alias_menu_item = BubbleMenuItem.new('Make Alias')
        @get_info_menu_item = BubbleMenuItem.new('Get Info')

        # Signals
        setup_signals
      end

      def set_icon(icon)
        @icon = icon
      end

      def fade_in(x, y, menu_type)
        @menu_type = menu_type

        if menu_type == MenuType::ICON
          add_child(@move_to_trash_menu_item)
          add_child(@copy_menu_item)
          add_child(@get_info_menu_item)
        else
          # Dim all icons
          @parent.desktop_icons&.icons_list&.each(&:dim_icon)

          # Check if we have anything in the clipboard
          clipboard_text = OnScreen.clipboard.wait_for_text

          if clipboard_text.nil? || clipboard_text.empty?
            @paste_menu_item.opacity = 10
            @paste_menu_item.reactive = false
          else
            @paste_menu_item.opacity = 255
            @paste_menu_item.reactive = true
          end

          # Hide 'New Folder' and 'Paste' item if we're not showing icons
          if OnScreen.show_desktop_icons
            add_child(@new_folder_menu_item)
            add_child(@paste_menu_item)
          end

          # If we have a web page wallpaper, show the 'refresh wallpaper' menu item
          add_child(@refresh_menu_item) if Utilities.wallpaper_type == 'web_page'

          add_child(@change_wallpaper_menu_item)
          add_child(@preferences_menu_item)
        end

        # Make sure we don't display off the screen
        x = 0 if x + 15 < 0
        x -= width + 15 if x >= Utilities.screen_width - width
        y -= height + 10 if y + height >= @parent.main_actor.height

        self.opacity = 0
        self.x = x
        self.y = y

        save_easing_state
        set_easing_duration(90)
        self.x = x + 15
        self.y = y + 15
        self.opacity = 255
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
      end

      def fade_out
        save_easing_state
        set_easing_duration(90)
        self.scale_x = 0.9
        self.scale_y = 0.9
        self.opacity = 0
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state

        remove_all_children

        # Undim all icons
        @parent.desktop_icons&.icons_list&.each(&:un_dim_icon)

        @icon = nil
      end

      private

      def setup_signals
        @new_folder_menu_item.signal_connect('button-press-event') do
          @parent.desktop_icons.create_new_folder
          true
        end

        @paste_menu_item.signal_connect('button-press-event') do
          clipboard_text = OnScreen.clipboard.wait_for_text
          @parent.desktop_icons.copy_to_desktop(clipboard_text) if clipboard_text
          true
        end

        @refresh_menu_item.signal_connect('button-press-event') do
          @parent.wallpaper_from_url(Utilities.web_page_url)
          true
        end

        @change_wallpaper_menu_item.signal_connect('button-press-event') do
          @parent.desktop_icons&.fade_out if OnScreen.show_desktop_icons
          fade_out

          if OnScreen.can_open_preferences
            OnScreen.can_open_preferences = false
            PreferencesWindow.new('wallpapers')
          end
          true
        end

        @preferences_menu_item.signal_connect('button-press-event') do
          if OnScreen.can_open_preferences
            OnScreen.can_open_preferences = false
            PreferencesWindow.new
          end
          true
        end

        # Icon items
        @copy_menu_item.signal_connect('button-press-event') do
          OnScreen.clipboard.text = @icon.file_path
          OnScreen.clipboard.store
          true
        end

        @move_to_trash_menu_item.signal_connect('button-press-event') do
          @icon.trash_icon

          source_file = Gio::File.new_for_path(@icon.file_path)
          begin
            source_file.trash(nil)
          rescue StandardError => e
            puts "Error deleting #{@icon.title_name}: #{e.message}"
          end
          true
        end

        @get_info_menu_item.signal_connect('button-press-event') do
          OnScreen.info_window ||= InfoWindow.new
          OnScreen.info_window.set_info_from_path(@icon.file_path)
          OnScreen.info_window.show_all
          true
        end
      end
    end
  end
end
