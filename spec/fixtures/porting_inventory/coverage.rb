module InventoryProbe
  class Example
    def value=(value)
      @value = value
    end

    def self.render
      :class_method
    end

    def render
      :instance_method
    end

    class << self
      def call
        :class_method
      end
    end

    def call
      :instance_method
    end

    module_eval <<~'SOURCE'
      def from_literal
        :runtime_method
      end
    SOURCE
  end
end
