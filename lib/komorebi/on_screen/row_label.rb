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
    class RowLabel < Gtk::EventBox
      attr_reader :name_label, :value_label

      CSS = <<~CSS
        *, *:disabled {
          transition: 150ms ease-in;
          background-color: transparent;
          background-image: none;
          border: none;
          border-color: transparent;
          box-shadow: inset 1px 2px rgba(0,0,0,0);
          border-radius: 3px;
          color: white;
          text-shadow: 0px 2px 3px rgba(0,0,0,0.9);
        }

        *:hover {
          transition: 50ms ease-out;
          border-style: outset;
          background-color: rgba(0, 0, 0, 0.9);
        }
      CSS

      def initialize(name_string)
        super()

        # Switch between mainBox and 'Copied' label
        @stack = Gtk::Stack.new
        @main_box = Gtk::Box.new(:horizontal, 20)
        @name_label = Gtk::Label.new(name_string)
        @value_label = Gtk::Label.new('Value')
        @copied_label = Gtk::Label.new("#{name_string} copied")

        self.margin = 10
        add_events(Gdk::EventMask::ALL_EVENTS_MASK)
        Utilities.apply_css([self], CSS)

        @stack.transition_type = :crossfade
        @stack.transition_duration = 300

        @value_label.wrap = true
        @value_label.max_width_chars = 19
        @value_label.ellipsize = Pango::EllipsizeMode::MIDDLE

        @name_label.halign = :start
        @value_label.halign = :end

        # Signals
        signal_connect('button-press-event') do
          # Set the clipboard's value
          OnScreen.clipboard.text = @value_label.label

          @stack.visible_child = @copied_label

          GLib::Timeout.add(600) do
            @stack.visible_child = @main_box
            false
          end

          true
        end

        @main_box.pack_start(@name_label)
        @main_box.pack_end(@value_label)

        @stack.add_named(@main_box, 'mainBox')
        @stack.add_named(@copied_label, 'copiedLabel')

        @stack.visible_child = @main_box

        add(@stack)
      end

      def set_value(value_string)
        @value_label.label = value_string
        @value_label.tooltip_text = value_string
      end
    end
  end
end
