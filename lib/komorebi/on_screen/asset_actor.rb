# frozen_string_literal: true

#
#  Copyright (C) 2015-2018 @christianloopp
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
    class AssetActor < Clutter::Actor
      attr_accessor :asset_animation_timeout

      def initialize(parent)
        super()

        @parent = parent
        @image = Clutter::Image.new
        @pixbuf = nil
        @asset_animation_timeout = nil

        # Animation-specific variables
        @clouds_direction = 'right'
        @fade_type = 'in'

        self.content = @image
      end

      def set_asset
        unless Utilities.asset_visible
          @pixbuf = nil
          fade_out
          return
        end

        asset_width = Utilities.asset_width
        asset_height = Utilities.asset_height
        screen_width = Utilities.screen_width
        screen_height = Utilities.screen_height

        asset_width = screen_width if asset_width <= 0
        asset_height = screen_height if asset_height <= 0

        asset_path = "/System/Resources/Komorebi/#{OnScreen.wallpaper_name}/assets.png"

        # Make sure the asset exists
        unless File.exist?(asset_path)
          puts "[WARNING]: asset with path: #{asset_path} does not exist"
          return
        end

        @pixbuf = if asset_width != 0 && asset_height != 0
                    GdkPixbuf::Pixbuf.new(file: asset_path, width: asset_width, height: asset_height)
                  else
                    GdkPixbuf::Pixbuf.new(file: asset_path)
                  end

        format = @pixbuf.has_alpha? ? Cogl::PixelFormat::RGBA_8888 : Cogl::PixelFormat::RGB_888
        @image.set_data(@pixbuf.pixels, format, @pixbuf.width, @pixbuf.height, @pixbuf.rowstride)

        self.x = 0
        self.y = 0
        self.opacity = 255
        remove_all_transitions

        set_margins

        if should_animate?
          animate
        else
          fade_in
        end
      end

      def fade_in(custom_duration = 90)
        save_easing_state
        set_easing_duration(custom_duration)
        self.opacity = 255
        set_easing_mode(Clutter::AnimationMode::LINEAR)
        restore_easing_state
      end

      def fade_out(custom_duration = 90)
        save_easing_state
        set_easing_duration(custom_duration)
        self.opacity = 0
        set_easing_mode(Clutter::AnimationMode::LINEAR)
        restore_easing_state
      end

      def should_animate?
        wallpaper_type = Utilities.wallpaper_type
        asset_animation_mode = Utilities.asset_animation_mode

        if wallpaper_type == 'video' ||
           wallpaper_type == 'web_page' ||
           asset_animation_mode == 'noanimation'

          if @asset_animation_timeout
            GLib::Source.remove(@asset_animation_timeout)
            @asset_animation_timeout = nil
          end

          remove_all_transitions
          fade_out

          return false
        end

        true
      end

      private

      def set_margins
        self.translation_y = 0
        self.translation_x = 0

        self.translation_y += Utilities.asset_margin_top
        self.translation_x -= Utilities.asset_margin_right
        self.translation_x += Utilities.asset_margin_left
        self.translation_y -= Utilities.asset_margin_bottom
      end

      def animate
        asset_animation_speed = Utilities.asset_animation_speed

        if asset_animation_speed <= 10
          asset_animation_speed = 100
          puts '[WARNING]: The Asset Animation Speed has been adjusted in this wallpaper. Please consider updating it to at least 100'
        end

        screen_width = Utilities.screen_width

        @asset_animation_timeout = GLib::Timeout.add(asset_animation_speed * 30) do
          case Utilities.asset_animation_mode
          when 'clouds'
            if @clouds_direction == 'right'
              if x + (width / 2) >= screen_width
                @clouds_direction = 'left'
              else
                save_easing_state
                set_easing_duration(asset_animation_speed * 100)
                self.x += 60
                set_easing_mode(Clutter::AnimationMode::LINEAR)
                restore_easing_state
              end
            elsif x <= 0
              @clouds_direction = 'right'
            else
              save_easing_state
              set_easing_duration(asset_animation_speed * 100)
              self.x -= 60
              set_easing_mode(Clutter::AnimationMode::LINEAR)
              restore_easing_state
            end
          when 'light'
            if @fade_type == 'in'
              fade_in(asset_animation_speed * 100)
              @fade_type = 'out'
            else
              fade_out(asset_animation_speed * 100)
              @fade_type = 'in'
            end
          end

          true
        end
      end
    end
  end
end
