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
    class WallpapersSelector < Gtk::ScrolledWindow
      PATH = '/System/Resources/Komorebi/'

      # Signal when wallpaper changed
      # Define using signal_connect('wallpaper-changed') { }

      def initialize
        super()

        OnScreen.thumbnails_list = []

        @grid = Gtk::Grid.new
        @row = 0
        @column = 0

        set_policy(:never, :automatic)
        self.vexpand = true
        self.margin = 20

        @grid.halign = :center
        @grid.row_spacing = 5
        @grid.column_spacing = 20

        get_wallpapers

        add(@grid)
      end

      def get_wallpapers
        clear_grid

        OnScreen.thumbnails_list.clear

        wallpapers_folder = Gio::File.new_for_path('/System/Resources/Komorebi')

        begin
          enumerator = wallpapers_folder.enumerate_children('standard::*', :nofollow_symlinks)

          while (info = enumerator.next_file)
            next unless info.file_type == Gio::FileType::DIRECTORY

            name = info.name
            full_path = "#{PATH}#{name}"

            # Check if we have a valid wallpaper
            if File.exist?("#{full_path}/wallpaper.jpg") && File.exist?("#{full_path}/config")
              thumbnail = Thumbnail.new(PATH, name)

              # Signals
              thumbnail.signal_connect('clicked') { signal_emit('wallpaper-changed') }

              add_thumbnail(thumbnail)
              OnScreen.thumbnails_list << thumbnail
            else
              puts "[WARNING]: Found an invalid wallpaper with name: #{name}"
            end
          end
        rescue StandardError
          puts "Could not read directory '/System/Resources/Komorebi/'"
        end
      end

      private

      # Adds a thumbnail to the grid
      def add_thumbnail(thumbnail)
        @grid.attach(thumbnail, @column, @row, 1, 1)

        if @column >= 3
          @row += 1
          @column = 0
        else
          @column += 1
        end

        thumbnail.show_all
      end

      # Clears the grid
      def clear_grid
        @grid.children.each do |widget|
          @grid.remove(widget)
        end

        @column = 0
        @row = 0
      end
    end

    # Register custom signal
    WallpapersSelector.type_register
    WallpapersSelector.signal_new('wallpaper-changed', GLib::Signal::RUN_FIRST, nil, GLib::Type['void'], [])
  end
end
