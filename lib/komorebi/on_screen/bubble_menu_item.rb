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
    class BubbleMenuItem < Clutter::Actor
      attr_reader :text

      def initialize(title)
        super()

        @text = Clutter::Text.new

        # Properties
        self.reactive = true
        self.x_align = Clutter::ActorAlign::START
        self.x_expand = true
        self.margin_top = 5

        @text.font_name = 'Lato 15'
        @text.text = title
        @text.color = Clutter::Color.new(255, 255, 255, 255)

        # Signals
        setup_signals

        add_child(@text)
      end

      private

      def setup_signals
        signal_connect('button-press-event') do
          self.opacity = 100
          false
        end

        signal_connect('motion-event') do
          self.opacity = 200
          false
        end

        signal_connect('leave-event') do
          self.opacity = 255
          false
        end
      end
    end
  end
end
