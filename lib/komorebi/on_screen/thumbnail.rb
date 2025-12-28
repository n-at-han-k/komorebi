# frozen_string_literal: true

#
#  Copyright (C) 2012-2013 @christianloopp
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
    class Thumbnail < Gtk::EventBox
      attr_reader :name

      # Signal when clicked
      # Define using signal_connect('clicked') { }

      def initialize(path, name)
        super()

        @name = name

        @overlay = Gtk::Overlay.new
        @thumbnail_image = Gtk::Image.new
        @border_image = Gtk::Image.new(file: '/System/Resources/Komorebi/thumbnail_border.svg')
        @revealer = Gtk::Revealer.new

        add_events(Gdk::EventMask::BUTTON_RELEASE_MASK)

        @revealer.transition_duration = 200
        @revealer.transition_type = :crossfade

        @thumbnail_image.pixbuf = GdkPixbuf::Pixbuf.new(
          file: "#{path}#{name}/wallpaper.jpg",
          width: 150,
          height: 100
        )

        # Signals
        signal_connect('button-release-event') do
          OnScreen.wallpaper_name = name
          show_border
          signal_emit('clicked')

          Utilities.read_wallpaper_file
          Utilities.update_configuration_file

          Komorebi.background_windows&.each(&:initialize_config_file)

          OnScreen.thumbnails_list.each do |thumbnail|
            thumbnail.hide_border if thumbnail.name != name
          end

          true
        end

        @revealer.reveal_child = (OnScreen.wallpaper_name == name)

        # Add widgets
        @revealer.add(@border_image)
        @overlay.add(@thumbnail_image)
        @overlay.add_overlay(@revealer)
        add(@overlay)
      end

      def self.add_thumbnail
        thumbnail = allocate
        thumbnail.send(:initialize_add)
        thumbnail
      end

      # Shows the border
      def show_border
        @revealer.reveal_child = true
      end

      # Hides the border
      def hide_border
        @revealer.reveal_child = false
      end

      private

      def initialize_add
        @overlay = Gtk::Overlay.new
        @thumbnail_image = Gtk::Image.new
        @revealer = Gtk::Revealer.new

        @thumbnail_image.pixbuf = GdkPixbuf::Pixbuf.new(
          file: '/System/Resources/Komorebi/thumbnail_add.svg',
          width: 150,
          height: 100
        )

        @overlay.add(@thumbnail_image)
        add(@overlay)
      end
    end

    # Register custom signal
    Thumbnail.type_register
    Thumbnail.signal_new('clicked', GLib::Signal::RUN_FIRST, nil, GLib::Type['void'], [])
  end
end
