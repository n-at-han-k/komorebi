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
    class DateTimeBox < Clutter::Actor
      attr_reader :text_container_actor, :time_text, :date_text
      attr_reader :shadow_container_actor, :time_shadow_text, :date_shadow_text
      attr_accessor :timeout

      def initialize(parent)
        super()

        @parent = parent
        @timeout = nil
        @time_format = '%l:%M %p'

        @text_container_actor = Clutter::Actor.new
        @time_text = Clutter::Text.new
        @date_text = Clutter::Text.new

        @shadow_container_actor = Clutter::Actor.new
        @time_shadow_text = Clutter::Text.new
        @date_shadow_text = Clutter::Text.new

        # Vertical Box Layout
        @box_layout = Clutter::BoxLayout.new
        @box_layout.orientation = Clutter::Orientation::VERTICAL

        @shadow_box_layout = Clutter::BoxLayout.new
        @shadow_box_layout.orientation = Clutter::Orientation::VERTICAL

        @drag_action = Clutter::DragAction.new

        # Properties
        @text_container_actor.layout_manager = @box_layout
        @shadow_container_actor.layout_manager = @shadow_box_layout

        self.background_color = Clutter::Color.new(0, 0, 0, 0)
        self.opacity = 0
        self.reactive = true

        @text_container_actor.background_color = Clutter::Color.new(0, 0, 0, 0)
        @shadow_container_actor.background_color = Clutter::Color.new(0, 0, 0, 0)

        @time_text.x_expand = true
        @time_text.y_expand = true

        @time_shadow_text.x_expand = true
        @time_shadow_text.y_expand = true

        # Signals
        setup_signals

        @shadow_container_actor.add_effect(Clutter::BlurEffect.new)

        add_action(@drag_action)

        @text_container_actor.add_child(@time_text)
        @text_container_actor.add_child(@date_text)

        @shadow_container_actor.add_child(@time_shadow_text)
        @shadow_container_actor.add_child(@date_shadow_text)

        add_child(@shadow_container_actor)
        add_child(@text_container_actor)
      end

      def set_date_time
        set_alignment
        set_rotation

        fade_in if opacity < 1

        self.opacity = Utilities.date_time_alpha
        @shadow_container_actor.opacity = Utilities.date_time_shadow_alpha

        set_position

        @time_text.signal_connect('notify::width') do
          set_position
          set_margins
        end

        return if @timeout # No need to rerun

        @timeout = GLib::Timeout.add(200) do
          @time_format = OnScreen.time_twenty_four ? '%H:%M' : '%l:%M %p'

          glib_time = Time.now.strftime(@time_format)
          glib_date = Time.now.strftime('%A, %B %e')

          date_time_color = Utilities.date_time_color
          date_time_time_font = Utilities.date_time_time_font
          date_time_date_font = Utilities.date_time_date_font
          date_time_shadow_color = Utilities.date_time_shadow_color

          @time_text.markup = "<span color='#{date_time_color}' font='#{date_time_time_font}'>#{glib_time}</span>"
          @date_text.markup = "<span color='#{date_time_color}' font='#{date_time_date_font}'>#{glib_date}</span>"

          # Apply same to shadows
          @time_shadow_text.markup = "<span color='#{date_time_shadow_color}' font='#{date_time_time_font}'>#{glib_time}</span>"
          @date_shadow_text.markup = "<span color='#{date_time_shadow_color}' font='#{date_time_date_font}'>#{glib_date}</span>"

          true
        end
      end

      def set_alignment
        alignment = case Utilities.date_time_alignment
                    when 'start' then Clutter::ActorAlign::START
                    when 'center' then Clutter::ActorAlign::CENTER
                    else Clutter::ActorAlign::END
                    end

        @time_text.x_align = alignment
        @time_shadow_text.x_align = alignment
      end

      def set_rotation
        self.rotation_angle_x = Utilities.date_time_rotation_x
        self.rotation_angle_y = Utilities.date_time_rotation_y
        self.rotation_angle_z = Utilities.date_time_rotation_z
      end

      def set_position
        main_actor = @parent.main_actor

        case Utilities.date_time_position
        when 'top_right'
          self.x = main_actor.width - width
          self.y = 0
        when 'top_center'
          self.x = (main_actor.width / 2) - (width / 2)
          self.y = 0
        when 'top_left'
          self.x = 0
          self.y = 0
        when 'center_right'
          self.x = main_actor.width - width
          self.y = (main_actor.height / 2) - (height / 2)
        when 'center'
          self.x = (main_actor.width / 2) - (width / 2)
          self.y = (main_actor.height / 2) - (height / 2)
        when 'center_left'
          self.x = 0
          self.y = (main_actor.height / 2) - (height / 2)
        when 'bottom_right'
          self.x = main_actor.width - width
          self.y = main_actor.height - height
        when 'bottom_center'
          self.x = (main_actor.width / 2) - (width / 2)
          self.y = main_actor.height - height
        when 'bottom_left'
          self.x = 0
          self.y = main_actor.height - height
        end
      end

      def set_margins
        self.translation_y = 0
        self.translation_x = 0

        self.translation_y += Utilities.date_time_margin_top
        self.translation_x -= Utilities.date_time_margin_right
        self.translation_x += Utilities.date_time_margin_left
        self.translation_y -= Utilities.date_time_margin_bottom
      end

      def fade_in(custom_duration = 90)
        save_easing_state
        set_easing_duration(custom_duration)
        self.opacity = Utilities.date_time_alpha
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state

        self.reactive = true
      end

      def fade_out
        save_easing_state
        set_easing_duration(90)
        self.opacity = 0
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state

        self.reactive = false
      end

      private

      def setup_signals
        @drag_action.signal_connect('drag-end') do
          # Disable Parallax
          Utilities.date_time_parallax = false

          screen_width = Utilities.screen_width
          screen_height = Utilities.screen_height

          # Check if we're at the passing the edge of the screen
          move_to(0) if x < 0
          move_to(screen_width - width, -1) if x + width > screen_width
          move_to(-1, 0) if y < 0
          move_to(-1, screen_height - height) if y + height > screen_height
        end
      end

      def move_to(new_x = -1, new_y = -1)
        save_easing_state
        set_easing_duration(90)
        self.x = new_x unless new_x == -1
        self.y = new_y unless new_y == -1
        set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        restore_easing_state
      end
    end
  end
end
