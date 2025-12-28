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
    class InfoWindow < Gtk::Window
      attr_reader :title_label, :size_label, :location_label, :type_label,
                  :accessed_label, :modified_label, :owner_label

      HEADER_BAR_CSS = <<~CSS
        * {
          background-color: rgba(25,25,25,0.7);
          border-width: 0px;
          box-shadow: none;
          border-top-left-radius: 0.6em;
          border-top-right-radius: 0.6em;
          border-color: transparent;
        }
      CSS

      WINDOW_CSS = <<~CSS
        * {
          background-color: rgba(25,25,25,0.7);
          border-width: 0px;
          box-shadow: none;
          border-bottom-left-radius: 0.6em;
          border-bottom-right-radius: 0.6em;
          color: white;
        }
      CSS

      SEPARATOR_CSS = <<~CSS
        * {
          color: rgba(51,51,51,0.6);
        }
      CSS

      def initialize
        super()

        # Box containing everything
        @main_box = Gtk::Box.new(:vertical, 0)

        # Box contains close button (acts like HeaderBar)
        @header_bar = Gtk::Box.new(:horizontal, 5)

        # Box contains title label, and size
        @top_box = Gtk::Box.new(:vertical, 5)

        # Close/Hide button
        @close_button = Gtk::Button.new

        # File/Directory title
        @title_label = Gtk::Label.new('No name')

        # File/Directory size
        @size_label = Gtk::Label.new('Size unknown')

        # Separator
        @separator = Gtk::Separator.new(:horizontal)

        # Box more file info and properties
        @file_info_box = Gtk::Box.new(:vertical, 5)

        # Location
        @location_label = RowLabel.new('Location')

        # Type
        @type_label = RowLabel.new('Type')

        # Accessed
        @accessed_label = RowLabel.new('Accessed')

        # Modified
        @modified_label = RowLabel.new('Modified')

        # Owner
        @owner_label = RowLabel.new('Owner')

        # Configure the window
        set_size_request(340, 390)
        self.resizable = false
        set_titlebar(@header_bar)
        Utilities.add_alpha([self])
        Utilities.apply_css([self], WINDOW_CSS)

        # Configure widgets
        Utilities.apply_css([@header_bar], HEADER_BAR_CSS)
        @close_button.halign = :start

        @title_label.halign = :center
        @title_label.wrap = true
        @title_label.max_width_chars = 19
        @title_label.ellipsize = Pango::EllipsizeMode::MIDDLE
        @title_label.selectable = true

        @separator.margin_top = 10
        @separator.margin_bottom = 10
        Utilities.apply_css([@separator], SEPARATOR_CSS)

        @file_info_box.margin = 20

        # Signals
        @close_button.signal_connect('button-press-event') do
          hide
          true
        end

        # Add widgets
        @close_button.add(Gtk::Image.new(file: '/System/Resources/Komorebi/close_btn.svg'))
        @header_bar.pack_start(@close_button, expand: false, fill: false)

        @top_box.add(@title_label)
        @top_box.add(@size_label)

        @file_info_box.add(@location_label)
        @file_info_box.add(@type_label)
        @file_info_box.add(@accessed_label)
        @file_info_box.add(@modified_label)
        @file_info_box.add(@owner_label)

        @main_box.add(@top_box)
        @main_box.add(@separator)
        @main_box.add(@file_info_box)
        add(@main_box)

        @close_button.grab_focus
      end

      # Set window information
      def set_info_from_path(path)
        file = Gio::File.new_for_path(path)
        file_info = file.query_info(
          [
            Gio::FILE_ATTRIBUTE_STANDARD_SIZE,
            Gio::FILE_ATTRIBUTE_STANDARD_TYPE,
            Gio::FILE_ATTRIBUTE_STANDARD_CONTENT_TYPE,
            Gio::FILE_ATTRIBUTE_TIME_ACCESS,
            Gio::FILE_ATTRIBUTE_TIME_CHANGED,
            Gio::FILE_ATTRIBUTE_OWNER_USER
          ].join(','),
          :none
        )

        accessed_time = file_info.get_attribute_uint64(Gio::FILE_ATTRIBUTE_TIME_ACCESS)
        modified_time = file_info.get_attribute_uint64(Gio::FILE_ATTRIBUTE_TIME_CHANGED)
        owner = file_info.get_attribute_string(Gio::FILE_ATTRIBUTE_OWNER_USER)

        @title_label.markup = "<span font='Lato 13'>#{GLib.markup_escape_text(File.basename(path))}</span>"
        @size_label.markup = "<span font='Lato 10'>#{GLib.format_size(file_info.size)}</span>"

        @location_label.set_value(path)
        @type_label.set_value(file_info.content_type)
        @accessed_label.set_value(Utilities.format_date_time(Time.at(accessed_time)))
        @modified_label.set_value(Utilities.format_date_time(Time.at(modified_time)))
        @owner_label.set_value(owner)
      end
    end
  end
end
