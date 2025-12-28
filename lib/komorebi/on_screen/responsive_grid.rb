# frozen_string_literal: true

#
#  Copyright (C) 2016-2017 @christianloopp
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
    class ResponsiveGrid < Clutter::Actor
      attr_accessor :items_limit

      def initialize
        super()

        @items_limit = 8

        # Layouts (HORIZONTAL/VERTICAL)
        @horizontal_layout = Clutter::BoxLayout.new
        @horizontal_layout.orientation = Clutter::Orientation::HORIZONTAL
        @horizontal_layout.spacing = 50

        @vertical_layout = Clutter::BoxLayout.new
        @vertical_layout.orientation = Clutter::Orientation::VERTICAL
        @vertical_layout.spacing = 30

        self.layout_manager = @horizontal_layout
        self.y_align = Clutter::ActorAlign::START
      end

      def append(item)
        if last_child && last_child.n_children < @items_limit
          last_child.add_child(item)
          return
        end

        # Create a new column and add the new item to it
        column_actor = Clutter::Actor.new
        column_layout = Clutter::BoxLayout.new
        column_layout.orientation = Clutter::Orientation::VERTICAL
        column_layout.spacing = 30
        column_actor.layout_manager = column_layout
        column_actor.y_align = Clutter::ActorAlign::START
        column_actor.y_expand = true

        column_actor.add_child(item)
        add_child(column_actor)
      end

      def clear_icons
        children.each do |child|
          child.destroy_all_children
          remove_child(child)
        end
      end

      protected

      attr_reader :horizontal_layout, :vertical_layout
    end
  end
end
