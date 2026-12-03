module Lrama
  class Digraph(TNode, TSet)
    def initialize(@nodes : Array(TNode), @relation : Hash(TNode, Array(TNode)), @base : Hash(TNode, TSet))
      @stack = [] of TNode
      @index = Hash(TNode, Int32).new(0)
      @result = {} of TNode => TSet
    end

    def compute
      @nodes.each do |node|
        next unless @index[node] == 0
        traverse(node)
      end
      @result
    end

    private def traverse(node : TNode)
      # Traversal frames are separate from the stack of unfinished components.
      frames = [{node, 0, 0}]
      while frame = frames.last?
        current, depth, offset = frame
        if depth == 0
          @stack << current
          depth = @stack.size
          frames[-1] = {current, depth, offset}
          @index[current] = depth
          @result[current] = @base[current]
        end

        neighbors = @relation[current]?
        if neighbors && offset < neighbors.size
          neighbor = neighbors[offset]
          if @index[neighbor] == 0
            frames << {neighbor, 0, 0}
            next
          end
          @index[current] = {@index[current], @index[neighbor]}.min
          @result[current] = @result[current] | @result[neighbor]
          frames[-1] = {current, depth, offset + 1}
        else
          finish_component(current, depth)
          frames.pop
        end
      end
    end

    private def finish_component(node : TNode, depth : Int32)
      return unless @index[node] == depth

      while item = @stack.pop?
        @index[item] = Int32::MAX
        break if item == node
        @result[item] = @result[node]
      end
    end
  end
end
