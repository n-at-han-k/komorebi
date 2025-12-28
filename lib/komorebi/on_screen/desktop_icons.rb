# frozen_string_literal: true

#
#  Copyright (C) 2012-2017 @christianloopp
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
# Copied from ManagerForKedos - @christianloopp
#

module Komorebi
  module OnScreen
    class DesktopIcons < ResponsiveGrid
      attr_reader :icons_list, :window

      def initialize(parent)
        super()

        @parent = parent
        @desktop_path = GLib.get_user_special_dir(GLib::UserDirectory::DESKTOP)

        Utilities.desktop_path = @desktop_path
        OnScreen.info_window = InfoWindow.new
        @icons_list = []

        self.margin_top = 60
        self.margin_left = 120
        self.y_expand = true
        Utilities.icon_size = 64

        monitor_changes
        get_desktops
      end

      def window
        @parent
      end

      # Watch for changes
      def monitor_changes
        file = Gio::File.new_for_path(@desktop_path)
        @file_monitor = file.monitor(:none)

        @file_monitor.signal_connect('changed') do |_monitor, _file, _other_file, event|
          if event == Gio::FileMonitorEvent::DELETED || event == Gio::FileMonitorEvent::CREATED
            get_desktops
            add_icons_from_queue
          end
        end
      end

      # Get .desktop(s)
      def get_desktops
        @icons_list.clear
        grab_desktop_paths
        add_trash_icon
      end

      # Adds all icons from the queue
      def add_icons_from_queue
        screen_height = Utilities.screen_height || 768
        @items_limit = (screen_height / (83 + @vertical_layout.spacing)).round

        clear_icons
        destroy_all_children

        @icons_list.each do |icon|
          append(icon)
          icon.un_dim_icon
        end
      end

      # Async get desktop items
      def grab_desktop_paths
        desktop_file = Gio::File.new_for_path(@desktop_path)
        enumerator = desktop_file.enumerate_children('standard::*', :nofollow_symlinks)

        while (info = enumerator.next_file)
          file_path = File.join(@desktop_path, info.name)
          name = info.name
          icon_pixbuf = nil
          path = file_path
          d_file = Gio::File.new_for_path(file_path)
          icon = nil

          # Check if the file is .desktop
          if d_file.basename.end_with?('.desktop')
            key_file = GLib::KeyFile.new
            begin
              key_file.load_from_file(d_file.path, :none)

              # Make sure the keyFile has the required keys
              next unless key_file.has_key?('Desktop Entry', 'Name') &&
                          key_file.has_key?('Desktop Entry', 'Icon') &&
                          key_file.has_key?('Desktop Entry', 'Exec')

              name = key_file.get_string('Desktop Entry', 'Name')
              icon_path = key_file.get_string('Desktop Entry', 'Icon')
              icon_pixbuf = Utilities.get_icon_from(icon_path, Utilities.icon_size || 64)
              path = key_file.get_string('Desktop Entry', 'Exec')

              icon = Icon.new(self, name, icon_pixbuf, path, d_file.path, is_executable: true)
            rescue StandardError
              next
            end
          else
            icon_path = load_icon(d_file)

            if icon_path.nil?
              if d_file.query_file_type(:none) == Gio::FileType::DIRECTORY
                icon_path = 'folder'
              else
                begin
                  icon_query = d_file.query_info('standard::icon', :none).icon.to_s.split(' ')
                  icon_path = icon_query.last if icon_query.length > 1
                rescue StandardError
                  icon_path = 'application-default-icon'
                end
              end
              icon_pixbuf = Utilities.get_icon_from(icon_path, Utilities.icon_size || 64)
            else
              icon_pixbuf = GdkPixbuf::Pixbuf.new(file: icon_path,
                                                   width: Utilities.icon_size || 64,
                                                   height: Utilities.icon_size || 64)
            end

            icon = Icon.new(self, name, icon_pixbuf, '', d_file.path, is_executable: false)
          end

          @icons_list << icon if icon
        end
      end

      # Adds trash icon
      def add_trash_icon
        @icons_list << Icon.trash(self)
      end

      # Creates a new folder
      def create_new_folder
        untitled_folder = Gio::File.new_for_path(get_untitled_folder_name)
        untitled_folder.make_directory_async(GLib::PRIORITY_DEFAULT, nil) { }
      end

      # Pastes a file from a given path to desktop
      def copy_to_desktop(path)
        return if path.nil? || path.empty?

        file = Gio::File.new_for_path(path)
        desktop_file = Gio::File.new_for_path(File.join(@desktop_path, file.basename))
        file.copy(desktop_file, :none, nil, nil)
      end

      # Finds the icon of a file and returns as string
      def load_icon(file)
        # Check if it's a .desktop
        if file.basename.end_with?('.desktop')
          begin
            key_file = GLib::KeyFile.new
            key_file.load_from_file(file.path, :none)
            return key_file.get_string('Desktop Entry', 'Icon')
          rescue StandardError
            return nil
          end
        end

        begin
          info = file.query_info('thumbnail::path,standard::icon,metadata::custom-icon-name', :none)

          # Look for a thumbnail
          thumb_icon = info.get_attribute_byte_string('thumbnail::path')
          return thumb_icon if thumb_icon && !thumb_icon.empty?
        rescue StandardError
          # Ignore errors
        end

        nil
      end

      def fade_in
        save_easing_state
        set_easing_duration(200)
        self.opacity = 255
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
      end

      def fade_out
        save_easing_state
        set_easing_duration(200)
        self.opacity = 0
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
      end

      private

      # Returns a new Untitled Folder name
      def get_untitled_folder_name(count = 0)
        path = File.join(@desktop_path, "New Folder(#{count})")
        return get_untitled_folder_name(count + 1) if File.exist?(path)

        path
      end
    end
  end
end
