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
# Copied from ManagerForKedos - @christianloopp
#

module Komorebi
  module OnScreen
    module IconType
      NORMAL = 0
      EDIT = 1
      TRASH = 2
    end

    class Icon < Clutter::Actor
      attr_reader :file_path, :exec_path, :title_name

      def initialize(parent, name, pixbuf, exec_path, file_path, is_executable: false)
        super()

        @parent = parent
        @file_path = file_path
        @exec_path = exec_path
        @title_name = name
        @is_executable = is_executable
        @icon_type = IconType::NORMAL

        setup_common
        setup_icon_image(pixbuf)
        setup_title
        setup_signals
      end

      def self.trash(parent)
        icon = allocate
        icon.send(:initialize_trash, parent)
        icon
      end

      def self.new_folder(parent)
        icon = allocate
        icon.send(:initialize_new_folder, parent)
        icon
      end

      def trash_icon
        save_easing_state
        set_easing_duration(90)
        self.scale_x = 0.9
        self.scale_y = 0.9
        self.opacity = 0
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
      end

      def dim_icon
        save_easing_state
        set_easing_duration(400)
        self.opacity = 100
        @title_text.opacity = 100
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
        true
      end

      def un_dim_icon(with_scale: false)
        if with_scale
          self.scale_y = 0.5
          self.scale_x = 0.5
        end

        save_easing_state
        set_easing_duration(400)
        self.opacity = 255
        if with_scale
          self.scale_y = 1.0
          self.scale_x = 1.0
        end
        @title_text.opacity = 255
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
        true
      end

      def activate_rename_mode
        # TODO: Implement rename mode
      end

      private

      def initialize_trash(parent)
        @parent = parent
        @title_name = 'Trash'
        @icon_type = IconType::TRASH

        setup_common

        pixbuf = Utilities.get_icon_from('user-trash', 64)
        setup_icon_image(pixbuf)

        @title_text.markup = "<span color='white' font='Lato Bold 11'>Trash</span>"
        setup_signals
      end

      def initialize_new_folder(parent)
        @parent = parent
        @icon_type = IconType::EDIT

        setup_common

        pixbuf = Utilities.get_icon_from('folder', 64)
        setup_icon_image(pixbuf)
        setup_signals
      end

      def setup_common
        @box_layout = Clutter::BoxLayout.new
        @box_layout.orientation = Clutter::Orientation::VERTICAL

        @icon_actor = Clutter::Actor.new
        @icon_image = Clutter::Image.new
        @title_text = Clutter::Text.new
        @drag_action = Clutter::DragAction.new

        # Properties
        self.layout_manager = @box_layout
        self.reactive = true
        self.height = 83
        self.opacity = 0
        set_pivot_point(0.5, 0.5)

        icon_size = Utilities.icon_size || 64
        @icon_actor.set_size(icon_size, icon_size)

        @title_text.line_wrap = true
        @title_text.max_length = 10
        @title_text.ellipsize = Pango::EllipsizeMode::END

        @icon_actor.add_action(@drag_action)
        @icon_actor.content = @icon_image
        add_child(@icon_actor)
        add_child(@title_text)
      end

      def setup_icon_image(pixbuf)
        return unless pixbuf

        icon_size = Utilities.icon_size || 64
        format = pixbuf.has_alpha? ? Cogl::PixelFormat::RGBA_8888 : Cogl::PixelFormat::RGB_888
        @icon_image.set_data(pixbuf.pixels, format, icon_size, icon_size, pixbuf.rowstride)
      end

      def setup_title
        @title_text.markup = "<span color='white' font='Lato Bold 11'>#{GLib.markup_escape_text(@title_name)}</span>"
      end

      def setup_signals
        signal_connect('button-press-event') do |_actor, event|
          # We don't show animations when right-click button is pressed
          scaled_scale unless event.button == 3
          true
        end

        signal_connect('button-release-event') do |_actor, event|
          next true unless OnScreen.show_desktop_icons

          save_easing_state
          set_easing_duration(90)
          self.scale_x = 1.0
          self.scale_y = 1.0
          set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
          restore_easing_state

          case @icon_type
          when IconType::NORMAL
            if event.button == 1
              Gio::AppInfo.launch_default_for_uri("file://#{@file_path}", nil)
            elsif event.button == 3
              background_window = @parent.window
              bubble_menu = background_window.bubble_menu

              background_window.dim_wallpaper

              bubble_menu.fade_in(event.x, event.y, MenuType::ICON)
              bubble_menu.set_icon(self)

              # Dim our text
              @title_text.opacity = 50

              # Dim other icons
              @parent.icons_list.each do |icon|
                icon.dim_icon if icon.file_path != @file_path
              end
            end
          when IconType::TRASH
            Gio::AppInfo.launch_default_for_uri('trash://', nil)
          end

          true
        end
      end

      def scaled_scale
        save_easing_state
        set_easing_duration(90)
        self.scale_x = 0.9
        self.scale_y = 0.9
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
        true
      end
    end
  end
end
