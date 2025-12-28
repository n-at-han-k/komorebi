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
# Copied from Acis - @christianloopp
#

module Komorebi
  module Utilities
    class << self
      # Komorebi variables
      attr_accessor :desktop_path, :config_file_path, :config_file, :config_key_file

      # Screen variables
      attr_accessor :screen_height, :screen_width

      # Icons variables
      attr_accessor :icon_size

      # DateTime variables
      attr_accessor :date_time_parallax, :date_time_visible,
                    :date_time_margin_top, :date_time_margin_right,
                    :date_time_margin_left, :date_time_margin_bottom,
                    :date_time_rotation_x, :date_time_rotation_y, :date_time_rotation_z,
                    :date_time_position, :date_time_alignment, :date_time_always_on_top,
                    :date_time_color, :date_time_alpha,
                    :date_time_shadow_color, :date_time_shadow_alpha,
                    :date_time_time_font, :date_time_date_font

      # Wallpaper variables
      attr_accessor :wallpaper_key_file, :wallpaper_type, :video_file_name, :web_page_url,
                    :wallpaper_parallax

      # Asset variables
      attr_accessor :asset_visible, :asset_width, :asset_height,
                    :asset_animation_mode, :asset_animation_speed, :asset_position,
                    :asset_margin_top, :asset_margin_right, :asset_margin_left, :asset_margin_bottom

      # Returns an icon detected from file, IconTheme, etc.
      def get_icon_from(icon, size)
        return nil if icon.nil? || icon.empty?

        # Try those methods:
        # 1- Icon is a file, somewhere in '/'.
        # 2- Icon is an icon in a IconTheme.
        # 3- Icon isn't in the current IconTheme.
        # 4- Icon is not available, use default.
        if File.exist?(icon)
          return GdkPixbuf::Pixbuf.new(file: icon, width: size, height: size)
        end

        icon_theme = Gtk::IconTheme.default
        icon_theme.prepend_search_path('/usr/share/pixmaps/')

        begin
          icon_theme.load_icon(icon, size, Gtk::IconLookupFlags::FORCE_SIZE)
        rescue StandardError
          icon_theme.load_icon('application-default-icon', size, Gtk::IconLookupFlags::FORCE_SIZE)
        end
      end

      # Applies CSS theming for specified GTK+ Widget
      def apply_css(widgets, css)
        provider = Gtk::CssProvider.new
        provider.load(data: css)

        widgets.each do |widget|
          widget.style_context.add_provider(provider, Gtk::StyleProvider::PRIORITY_APPLICATION)
        end
      end

      # Allow alpha layer in the window
      def add_alpha(widgets)
        widgets.each do |widget|
          visual = widget.screen.rgba_visual || widget.screen.system_visual
          widget.set_visual(visual)
        end
      end

      # Formats the date and time into a human read-able version
      def format_date_time(date_time)
        if OnScreen.time_twenty_four
          date_time.strftime('%m/%d/%Y %H:%M')
        else
          date_time.strftime('%m/%d/%Y %l:%M %p')
        end
      end

      # Reads the .prop file
      def read_configuration_file
        # Default values
        OnScreen.wallpaper_name = 'foggy_sunny_mountain'
        OnScreen.time_twenty_four = true
        OnScreen.show_desktop_icons = true
        OnScreen.enable_video_wallpapers = true

        @config_file_path ||= File.join(Dir.home, '.Komorebi.prop')
        @config_key_file ||= GLib::KeyFile.new

        unless File.exist?(@config_file_path)
          puts 'No configuration file found. Creating one..'
          update_configuration_file
          return
        end

        puts 'Reading config file..'

        begin
          @config_key_file.load_from_file(@config_file_path, :none)
        rescue StandardError
          puts '[WARNING]: invalid configuration file found. Fixing..'
          update_configuration_file
          return
        end

        key_file_group = 'KomorebiProperties'

        # Make sure the config file has the required values
        unless @config_key_file.has_group?(key_file_group) &&
               @config_key_file.has_key?(key_file_group, 'WallpaperName') &&
               @config_key_file.has_key?(key_file_group, 'TimeTwentyFour') &&
               @config_key_file.has_key?(key_file_group, 'ShowDesktopIcons') &&
               @config_key_file.has_key?(key_file_group, 'EnableVideoWallpapers')
          puts '[WARNING]: invalid configuration file found. Fixing..'
          update_configuration_file
          return
        end

        OnScreen.wallpaper_name = @config_key_file.get_string(key_file_group, 'WallpaperName')
        OnScreen.time_twenty_four = @config_key_file.get_boolean(key_file_group, 'TimeTwentyFour')
        OnScreen.show_desktop_icons = @config_key_file.get_boolean(key_file_group, 'ShowDesktopIcons')
        OnScreen.enable_video_wallpapers = @config_key_file.get_boolean(key_file_group, 'EnableVideoWallpapers')
        fix_conflicts
      end

      # Updates the .prop file
      def update_configuration_file
        key_file_group = 'KomorebiProperties'

        @config_key_file ||= GLib::KeyFile.new
        @config_key_file.set_string(key_file_group, 'WallpaperName', OnScreen.wallpaper_name)
        @config_key_file.set_boolean(key_file_group, 'TimeTwentyFour', OnScreen.time_twenty_four)
        @config_key_file.set_boolean(key_file_group, 'ShowDesktopIcons', OnScreen.show_desktop_icons)
        @config_key_file.set_boolean(key_file_group, 'EnableVideoWallpapers', OnScreen.enable_video_wallpapers)

        @config_file_path ||= File.join(Dir.home, '.Komorebi.prop')
        File.delete(@config_file_path) if File.exist?(@config_file_path)
        File.write(@config_file_path, @config_key_file.to_data)
      end

      # Fixes conflicts with other environments
      def fix_conflicts
        # Disable/Enabled nautilus to fix bug when clicking on another monitor
        begin
          gnome_settings = Gio::Settings.new('org.gnome.desktop.background')
          gnome_settings.set_boolean('show-desktop-icons', false)
        rescue StandardError
          # Settings schema not available
        end

        # Check if we have nemo installed and disable its desktop icons
        begin
          nemo_settings = Gio::Settings.new('org.nemo.desktop')
          nemo_settings.set_boolean('show-desktop-icons', false)
        rescue StandardError
          # Nemo not installed
        end
      end

      def read_wallpaper_file
        # Check if the wallpaper exists
        # Also, make sure the wallpaper name is valid
        wallpaper_path = "/System/Resources/Komorebi/#{OnScreen.wallpaper_name}"
        wallpaper_config_path = "#{wallpaper_path}/config"

        if OnScreen.wallpaper_name.nil? || !File.exist?(wallpaper_path) || !File.exist?(wallpaper_config_path)
          OnScreen.wallpaper_name = 'foggy_sunny_mountain'
          wallpaper_path = "/System/Resources/Komorebi/#{OnScreen.wallpaper_name}"
          wallpaper_config_path = "#{wallpaper_path}/config"

          puts "[ERROR]: got an invalid wallpaper. Setting to default: #{OnScreen.wallpaper_name}"
        end

        # Init the wallpaperKeyFile (if we haven't already)
        @wallpaper_key_file ||= GLib::KeyFile.new

        # Read the config file
        @wallpaper_key_file.load_from_file(wallpaper_config_path, :none)

        # Wallpaper Info
        @wallpaper_type = @wallpaper_key_file.get_string('Info', 'WallpaperType')

        # DateTime
        @date_time_visible = @wallpaper_key_file.get_boolean('DateTime', 'Visible')
        @date_time_parallax = @wallpaper_key_file.get_boolean('DateTime', 'Parallax')

        @date_time_margin_left = @wallpaper_key_file.get_integer('DateTime', 'MarginLeft')
        @date_time_margin_top = @wallpaper_key_file.get_integer('DateTime', 'MarginTop')
        @date_time_margin_bottom = @wallpaper_key_file.get_integer('DateTime', 'MarginBottom')
        @date_time_margin_right = @wallpaper_key_file.get_integer('DateTime', 'MarginRight')

        @date_time_rotation_x = @wallpaper_key_file.get_double('DateTime', 'RotationX')
        @date_time_rotation_y = @wallpaper_key_file.get_double('DateTime', 'RotationY')
        @date_time_rotation_z = @wallpaper_key_file.get_double('DateTime', 'RotationZ')

        @date_time_position = @wallpaper_key_file.get_string('DateTime', 'Position')
        @date_time_alignment = @wallpaper_key_file.get_string('DateTime', 'Alignment')
        @date_time_always_on_top = @wallpaper_key_file.get_boolean('DateTime', 'AlwaysOnTop')

        @date_time_color = @wallpaper_key_file.get_string('DateTime', 'Color')
        @date_time_alpha = @wallpaper_key_file.get_integer('DateTime', 'Alpha')

        @date_time_shadow_color = @wallpaper_key_file.get_string('DateTime', 'ShadowColor')
        @date_time_shadow_alpha = @wallpaper_key_file.get_integer('DateTime', 'ShadowAlpha')

        @date_time_time_font = @wallpaper_key_file.get_string('DateTime', 'TimeFont')
        @date_time_date_font = @wallpaper_key_file.get_string('DateTime', 'DateFont')

        if @wallpaper_type == 'video'
          @video_file_name = @wallpaper_key_file.get_string('Info', 'VideoFileName')
          @wallpaper_parallax = false
          @asset_visible = false
          return
        end

        if @wallpaper_type == 'web_page'
          @web_page_url = @wallpaper_key_file.get_string('Info', 'WebPageUrl')
          @wallpaper_parallax = false
          @asset_visible = false
          return
        end

        # Wallpaper base image
        @wallpaper_parallax = @wallpaper_key_file.get_boolean('Wallpaper', 'Parallax')

        # Asset
        @asset_visible = @wallpaper_key_file.get_boolean('Asset', 'Visible')

        @asset_animation_mode = @wallpaper_key_file.get_string('Asset', 'AnimationMode')
        @asset_animation_speed = @wallpaper_key_file.get_integer('Asset', 'AnimationSpeed')

        @asset_width = @wallpaper_key_file.get_integer('Asset', 'Width')
        @asset_height = @wallpaper_key_file.get_integer('Asset', 'Height')

        # Set GNOME's wallpaper to this
        wallpaper_jpg_path = "/System/Resources/Komorebi/#{OnScreen.wallpaper_name}/wallpaper.jpg"
        begin
          gnome_settings = Gio::Settings.new('org.gnome.desktop.background')
          gnome_settings.set_string('picture-uri', "file://#{wallpaper_jpg_path}")
          gnome_settings.set_string('picture-options', 'stretched')
        rescue StandardError
          # Settings schema not available
        end
      end

      # Creates a new folder in desktop
      def create_new_folder(name, number = 0)
        new_folder_path = if number.positive?
                            File.join(@desktop_path, "#{name} (#{number})")
                          else
                            File.join(@desktop_path, name)
                          end

        if File.exist?(new_folder_path)
          create_new_folder(name, number + 1)
        else
          Dir.mkdir(new_folder_path)
        end
      end

      # Beautifies the name of the wallpaper
      def beautify_wallpaper_name(wallpaper_name)
        wallpaper_name.split('_').map(&:capitalize).join(' ')
      end

      # A dirty way to check if gstreamer is installed
      def can_play_videos?
        gst_paths = [
          '/usr/lib/gstreamer-1.0/libgstlibav.so',
          '/usr/lib64/gstreamer-1.0/libgstlibav.so',
          '/usr/lib/i386-linux-gnu/gstreamer-1.0/libgstlibav.so',
          '/usr/lib/x86_64-linux-gnu/gstreamer-1.0/libgstlibav.so'
        ]
        gst_paths.any? { |path| File.exist?(path) }
      end
    end
  end
end
