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
    class BackgroundWindow < Gtk::Window
      attr_reader :main_actor, :bubble_menu, :desktop_icons

      TARGETS = [
        Gtk::TargetEntry.new('text/uri-list', 0, 0)
      ].freeze

      def initialize(monitor_index)
        super()

        self.title = 'Desktop'

        # Get current monitor size
        get_monitor_size(monitor_index)

        @embed = ClutterGtk::Embed.new
        @embed.set_size_request(Utilities.screen_width, Utilities.screen_height)
        @main_actor = @embed.stage

        Utilities.desktop_path = GLib.get_user_special_dir(GLib::UserDirectory::DESKTOP)

        @desktop_icons = monitor_index.zero? ? DesktopIcons.new(self) : nil
        @bubble_menu = BubbleMenu.new(self)
        @asset_actor = AssetActor.new(self)
        @date_time_box = DateTimeBox.new(self)

        # WebView actor (if WebKit is available)
        begin
          require 'webkit2-gtk'
          @web_view = WebKit2Gtk::WebView.new
          @web_view_actor = ClutterGtk::Actor.new
          @web_view_actor.contents = @web_view
        rescue LoadError
          @web_view = nil
          @web_view_actor = nil
        end

        # Wallpaper pixbuf & image
        @wallpaper_actor = Clutter::Actor.new
        @wallpaper_pixbuf = nil
        @wallpaper_image = Clutter::Image.new

        # Video Wallpaper
        if OnScreen.enable_video_wallpapers
          begin
            require 'clutter-gstreamer'
            @video_playback = ClutterGst::Playback.new
            @video_content = ClutterGst::Content.new
            @video_playback.seek_flags = ClutterGst::SeekFlags::ACCURATE
            @video_content.player = @video_playback

            @video_playback.signal_connect('notify::progress') do
              if @video_playback.progress >= 1.0 && Utilities.wallpaper_type == 'video'
                @video_playback.progress = 0.0
                @video_playback.playing = true
              end
            end
          rescue LoadError
            @video_playback = nil
            @video_content = nil
          end
        end

        # Current animation mode
        @date_time_box_parallax = false

        # Gradient bg animation (if available)
        @gradient_background = ''

        # Setup widgets
        set_size_request(Utilities.screen_width, Utilities.screen_height)
        self.resizable = false
        self.type_hint = Gdk::WindowTypeHint::DESKTOP
        set_keep_below(true)
        self.app_paintable = false
        self.skip_pager_hint = true
        self.skip_taskbar_hint = true
        self.accept_focus = true
        stick
        self.decorated = false
        add_events(Gdk::EventMask::ENTER_NOTIFY_MASK |
                   Gdk::EventMask::POINTER_MOTION_MASK |
                   Gdk::EventMask::SMOOTH_SCROLL_MASK)
        Gtk::Drag.dest_set(self,
                           Gtk::DestDefaults::MOTION | Gtk::DestDefaults::DROP,
                           TARGETS,
                           Gdk::DragAction::MOVE)

        @main_actor.background_color = Clutter::Color.new(0, 0, 0, 255)

        @web_view_actor&.set_size(Utilities.screen_width, Utilities.screen_height)
        @wallpaper_actor.set_size(Utilities.screen_width, Utilities.screen_height)
        @asset_actor.set_size(Utilities.screen_width, Utilities.screen_height)
        @wallpaper_actor.set_pivot_point(0.5, 0.5)

        # Add widgets
        @main_actor.add_child(@wallpaper_actor)
        @main_actor.add_child(@date_time_box)
        @main_actor.add_child(@asset_actor)

        @main_actor.add_child(@desktop_icons) if @desktop_icons
        @main_actor.add_child(@bubble_menu)

        # Add the widgets
        add(@embed)

        initialize_config_file
        setup_signals
      end

      def initialize_config_file
        set_wallpaper

        if @desktop_icons
          if OnScreen.show_desktop_icons
            @desktop_icons.fade_in
          else
            @desktop_icons.fade_out
          end
        end

        if Utilities.date_time_visible
          if Utilities.date_time_always_on_top
            @main_actor.set_child_above_sibling(@date_time_box, @asset_actor)
          else
            @main_actor.set_child_below_sibling(@date_time_box, @asset_actor)
          end

          @date_time_box.set_date_time
        else
          @date_time_box.fade_out
        end

        if Utilities.wallpaper_type != 'video' &&
           Utilities.wallpaper_type != 'web_page' &&
           Utilities.asset_visible
          @asset_actor.set_asset
        else
          @asset_actor.should_animate?
        end
      end

      def dim_wallpaper
        @wallpaper_actor.save_easing_state
        @wallpaper_actor.set_easing_duration(400)
        @wallpaper_actor.opacity = 100
        @wallpaper_actor.set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        @wallpaper_actor.restore_easing_state

        @asset_actor.opacity = 0
        @date_time_box.opacity = 0

        true
      end

      def un_dim_wallpaper
        @wallpaper_actor.save_easing_state
        @wallpaper_actor.set_easing_duration(400)
        @wallpaper_actor.opacity = 255
        @wallpaper_actor.set_easing_mode(Clutter::AnimationMode::EASE_IN_SINE)
        @wallpaper_actor.restore_easing_state

        @asset_actor.opacity = 255 if Utilities.asset_visible
        @date_time_box.fade_in(200)

        if @desktop_icons
          if OnScreen.show_desktop_icons
            @desktop_icons.fade_in
          else
            @desktop_icons.fade_out
          end
        end

        true
      end

      # Loads a web page from a URL
      def wallpaper_from_url(url)
        return unless @web_view

        url = url.gsub('{{screen_width}}', Utilities.screen_width.to_s)
                 .gsub('{{screen_height}}', Utilities.screen_height.to_s)

        @web_view.load_uri(url)
      end

      # Shows the window
      def fade_in
        show_all
        @date_time_box.set_position

        @desktop_icons&.add_icons_from_queue
      end

      def contains_point?(x, y)
        wl, wt = position
        wr, wb = size
        wr += wl
        wb += wt

        x >= wl && y >= wt && x < wr && y < wb
      end

      private

      def get_monitor_size(monitor_index)
        screen = Gdk::Screen.default
        rectangle = screen.monitor_geometry(monitor_index)

        Utilities.screen_height = rectangle.height
        Utilities.screen_width = rectangle.width

        move(rectangle.x, rectangle.y)
      end

      def setup_signals
        signal_connect('button-release-event') do |_widget, event|
          # Hide the bubble menu
          if @bubble_menu.opacity > 0
            @bubble_menu.fade_out
            un_dim_wallpaper
            next true
          end

          # Show options
          if event.button == 3
            next false if @bubble_menu.opacity > 0

            if @desktop_icons
              if event.x >= @desktop_icons.x &&
                 event.x <= (@desktop_icons.x + @desktop_icons.width) &&
                 event.y >= @desktop_icons.y &&
                 event.y <= (@desktop_icons.y + @desktop_icons.height)
                next false
              end
            end

            @bubble_menu.fade_in(event.x, event.y, MenuType::DESKTOP)
            dim_wallpaper
          end

          false
        end

        signal_connect('motion-notify-event') do |_widget, event|
          # No parallax when menu is open
          next true if @bubble_menu.opacity > 0

          layer_coeff = 70

          if Utilities.date_time_parallax
            if Utilities.date_time_position == 'center'
              @date_time_box.x = ((@main_actor.width - @date_time_box.width) / 2 -
                                  (event.x - (@main_actor.width / 2)) / layer_coeff).to_f
              @date_time_box.y = ((@main_actor.height - @date_time_box.height) / 2 -
                                  (event.y - (@main_actor.height / 2)) / layer_coeff).to_f
            end
          end

          if Utilities.wallpaper_parallax
            @wallpaper_actor.x = ((@main_actor.width - @wallpaper_actor.width) / 2 -
                                  (event.x - (@main_actor.width / 2)) / layer_coeff).to_f
            @wallpaper_actor.y = ((@main_actor.height - @wallpaper_actor.height) / 2 -
                                  (event.y - (@main_actor.height / 2)) / layer_coeff).to_f
          end

          true
        end

        signal_connect('focus-out-event') do
          # Hide the bubble menu
          if @bubble_menu.opacity > 0
            @bubble_menu.fade_out
            un_dim_wallpaper
            next true
          end

          true
        end

        signal_connect('drag-motion') { dim_wallpaper }

        signal_connect('drag-leave') { un_dim_wallpaper }

        signal_connect('drag-data-received') do |_widget, context, _x, _y, selection_data, _info, time|
          selection_data.uris.each do |uri|
            file_path = URI.decode_www_form_component(uri.sub('file://', ''))

            file = Gio::File.new_for_path(file_path)
            desktop_file = Gio::File.new_for_path(
              File.join(Utilities.desktop_path, file.basename)
            )
            file.copy(desktop_file, :none, nil, nil)
          end

          Gtk::Drag.finish(context, true, false, time)
        end

        # Disable interactions with webView
        if @web_view
          @web_view.signal_connect('button-press-event') { true }

          @web_view.signal_connect('button-release-event') do |_widget, event|
            signal_emit('button-release-event', event)
            true
          end
        end
      end

      def set_wallpaper
        scale_width = Utilities.screen_width
        scale_height = Utilities.screen_height

        if Utilities.wallpaper_parallax
          @wallpaper_actor.scale_y = 1.05
          @wallpaper_actor.scale_x = 1.05
        else
          @wallpaper_actor.scale_y = 1.0
          @wallpaper_actor.scale_x = 1.0
        end

        if OnScreen.enable_video_wallpapers && @video_playback
          if Utilities.wallpaper_type == 'video'
            video_path = "file:///System/Resources/Komorebi/#{OnScreen.wallpaper_name}/#{Utilities.video_file_name}"
            @video_playback.uri = video_path
            @video_playback.playing = true

            @wallpaper_actor.content = @video_content

            return
          else
            @video_playback.playing = false
            @video_playback.uri = ''
          end
        end

        if Utilities.wallpaper_type == 'web_page'
          wallpaper_from_url(Utilities.web_page_url)

          @wallpaper_actor.content = nil
          @wallpaper_pixbuf = nil

          if @web_view_actor && @web_view_actor.parent != @wallpaper_actor
            @wallpaper_actor.add_child(@web_view_actor)
          end

          return
        else
          # Remove webViewActor
          if @web_view_actor && @web_view_actor.parent == @wallpaper_actor
            @wallpaper_actor.remove_child(@web_view_actor)
          end
        end

        @wallpaper_actor.content = @wallpaper_image

        wallpaper_path = "/System/Resources/Komorebi/#{OnScreen.wallpaper_name}/wallpaper.jpg"
        @wallpaper_pixbuf = GdkPixbuf::Pixbuf.new(
          file: wallpaper_path,
          width: scale_width,
          height: scale_height
        )

        @wallpaper_image.set_data(
          @wallpaper_pixbuf.pixels,
          Cogl::PixelFormat::RGB_888,
          @wallpaper_pixbuf.width,
          @wallpaper_pixbuf.height,
          @wallpaper_pixbuf.rowstride
        )
      end
    end
  end
end
