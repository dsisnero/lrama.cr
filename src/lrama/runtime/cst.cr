module Lrama
  module Runtime
    # Concrete Syntax Tree (CST) node reference
    struct NodeRef
      getter index : Int32

      def initialize(@index : Int32)
      end

      ROOT = new(0)
    end

    # CST node type
    enum NodeType
      Rule
      Token
      Error
      Elided  # Node that was elided (not created)
      Renamed # Node with custom name
    end

    # CST node data structure
    struct Node
      getter type : NodeType
      getter id : Int32           # Rule ID or Token symbol
      getter span : Span          # Source span
      getter child_count : Int32  # Number of children
      getter child_offset : Int32 # Offset to first child
      getter name : String?       # Custom name for renamed nodes

      def initialize(@type : NodeType, @id : Int32, @span : Span, @child_count : Int32, @child_offset : Int32, @name : String? = nil)
      end

      def self.rule(id : Int32, span : Span, child_count : Int32, child_offset : Int32, name : String? = nil)
        type = name ? NodeType::Renamed : NodeType::Rule
        new(type, id, span, child_count, child_offset, name)
      end

      def self.token(id : Int32, span : Span)
        new(NodeType::Token, id, span, 0, 0)
      end

      def self.error(span : Span)
        new(NodeType::Error, -1, span, 0, 0)
      end

      def self.elided(id : Int32, span : Span)
        new(NodeType::Elided, id, span, 0, 0)
      end

      # Get display name for node
      def display_name : String
        case @type
        when NodeType::Renamed
          @name || "renamed##{@id}"
        when NodeType::Rule
          "rule##{@id}"
        when NodeType::Token
          "token##{@id}"
        when NodeType::Error
          "error"
        when NodeType::Elided
          "elided##{@id}"
        else
          "unknown"
        end
      end
    end

    # Source span (byte offsets)
    struct Span
      getter start : Int32
      getter end : Int32

      def initialize(@start : Int32, @end : Int32)
      end

      def size
        @end - @start
      end

      def empty?
        @start == @end
      end
    end

    # Concrete Syntax Tree data storage
    class CstData
      getter nodes : Array(Node)
      getter source : String
      @parent_map : Hash(NodeRef, NodeRef?) # Maps child to parent

      def initialize(@source : String)
        @nodes = [] of Node
        @parent_map = {} of NodeRef => NodeRef?
        # Root node placeholder
        root_ref = NodeRef.new(0)
        @nodes << Node.rule(0, Span.new(0, 0), 0, 0)
        @parent_map[root_ref] = nil
      end

      # Add a rule node with parent relationship
      def add_rule(id : Int32, span : Span, child_count : Int32, name : String? = nil, parent : NodeRef? = nil) : NodeRef
        child_offset = @nodes.size
        node = Node.rule(id, span, child_count, child_offset, name)
        @nodes << node
        ref = NodeRef.new(@nodes.size - 1)
        @parent_map[ref] = parent
        ref
      end

      # Add an elided node (placeholder for elided rule)
      def add_elided(id : Int32, span : Span, parent : NodeRef? = nil) : NodeRef
        node = Node.elided(id, span)
        @nodes << node
        ref = NodeRef.new(@nodes.size - 1)
        @parent_map[ref] = parent
        ref
      end

      # Add a token node with parent relationship
      def add_token(id : Int32, span : Span, parent : NodeRef? = nil) : NodeRef
        node = Node.token(id, span)
        @nodes << node
        ref = NodeRef.new(@nodes.size - 1)
        @parent_map[ref] = parent
        ref
      end

      # Add an error node with parent relationship
      def add_error(span : Span, parent : NodeRef? = nil) : NodeRef
        node = Node.error(span)
        @nodes << node
        ref = NodeRef.new(@nodes.size - 1)
        @parent_map[ref] = parent
        ref
      end

      # Get parent of a node
      def parent(ref : NodeRef) : NodeRef?
        @parent_map[ref]?
      end

      # Update root node span
      def update_root_span(span : Span)
        if @nodes.size > 0
          root = @nodes[0]
          @nodes[0] = Node.rule(root.id, span, root.child_count, root.child_offset)
        end
      end

      # Get node by reference
      def [](ref : NodeRef) : Node
        @nodes[ref.index]
      end

      # Get child nodes
      def children(ref : NodeRef) : Array(NodeRef)
        node = self[ref]
        return [] of NodeRef if node.child_count == 0

        (0...node.child_count).map do |i|
          NodeRef.new(node.child_offset + i)
        end
      end

      # Get source text for a node
      def source_text(ref : NodeRef) : String
        node = self[ref]
        @source.byte_slice(node.span.start, node.span.size)
      end

      # Format CST as string
      def to_s(io : IO)
        print_node(io, NodeRef::ROOT, 0)
      end

      private def print_node(io : IO, ref : NodeRef, indent : Int32)
        node = self[ref]
        io << "  " * indent

        io << node.display_name
        io << " [#{node.span.start}..#{node.span.end}]"

        case node.type
        when NodeType::Rule, NodeType::Renamed
          children(ref).each do |child|
            io << "\n"
            print_node(io, child, indent + 1)
          end
        when NodeType::Token
          io << " '#{source_text(ref)}'"
        when NodeType::Error
          io << " '#{source_text(ref)}'"
        when NodeType::Elided
          io << " (elided)"
        end
      end
    end

    # CST-aware parser mixin
    module CstParser
      @cst_data : CstData?
      @cst_stack : Array(NodeRef) = [] of NodeRef
      @cst_markers : Hash(Int32, NodeRef) = {} of Int32 => NodeRef # Marker positions

      # Enable CST generation
      def enable_cst(source : String)
        @cst_data = CstData.new(source)
        @cst_stack.clear
        @cst_stack << NodeRef::ROOT
      end

      # Get CST data if enabled
      def cst_data : CstData?
        @cst_data
      end

      # Start a rule node
      protected def cst_start_rule(id : Int32, span_start : Int32, name : String? = nil)
        return unless cst = @cst_data

        # Get parent from stack
        parent = @cst_stack.last? unless @cst_stack.empty?

        # Create placeholder node
        ref = cst.add_rule(id, Span.new(span_start, span_start), 0, name, parent)
        @cst_stack << ref
      end

      # End a rule node
      protected def cst_end_rule(span_end : Int32, elide : Bool = false)
        return unless cst = @cst_data
        return if @cst_stack.size <= 1 # Don't pop root

        child_ref = @cst_stack.pop
        _parent_ref = @cst_stack.last

        # Update span
        node = cst[child_ref]
        span = Span.new(node.span.start, span_end)

        if elide
          # Replace with elided node
          cst.nodes[child_ref.index] = Node.elided(node.id, span)
        else
          # Count children added since this node was created
          child_count = cst.nodes.size - (child_ref.index + 1)

          # Update node (preserve custom name if any)
          current_name = node.name if node.type == NodeType::Renamed
          cst.nodes[child_ref.index] = Node.rule(node.id, span, child_count, node.child_offset, current_name)
        end

        # Add to parent's children
        # Note: In actual implementation, we'd need to track child offsets differently
      end

      # Rename current rule node
      protected def cst_rename_rule(name : String)
        return unless cst = @cst_data
        return if @cst_stack.empty?

        ref = @cst_stack.last
        node = cst[ref]

        # Update node with new name
        cst.nodes[ref.index] = Node.rule(node.id, node.span, node.child_count, node.child_offset, name)
      end

      # Set marker at current position
      protected def cst_set_marker(marker_id : Int32)
        return unless @cst_data
        return if @cst_stack.empty?

        @cst_markers[marker_id] = @cst_stack.last
      end

      # Create node at marker position
      protected def cst_create_at_marker(marker_id : Int32, rule_id : Int32, name : String? = nil)
        return unless cst = @cst_data

        marker_ref = @cst_markers[marker_id]?
        return unless marker_ref

        # Get the node at marker
        marker_node = cst[marker_ref]

        # Create new node as child of marker's parent
        parent = cst.parent(marker_ref)
        span = marker_node.span

        # Create the new node
        cst.add_rule(rule_id, span, 0, name, parent)

        # The new node should contain everything from marker to current position
        # This is complex to implement fully, but we have the basic structure
      end

      # End a rule node
      protected def cst_end_rule(span_end : Int32)
        return unless cst = @cst_data
        return if @cst_stack.size <= 1 # Don't pop root

        child_ref = @cst_stack.pop
        _parent_ref = @cst_stack.last

        # Update span
        node = cst[child_ref]
        span = Span.new(node.span.start, span_end)

        # Count children added since this node was created
        child_count = cst.nodes.size - (child_ref.index + 1)

        # Update node
        cst.nodes[child_ref.index] = Node.rule(node.id, span, child_count, node.child_offset)

        # Add to parent's children
        # Note: In actual implementation, we'd need to track child offsets differently
      end

      # Add a token node
      protected def cst_add_token(id : Int32, span : Span)
        return unless cst = @cst_data

        # Get parent from stack
        parent = @cst_stack.last? unless @cst_stack.empty?
        cst.add_token(id, span, parent)
      end

      # Add an error node
      protected def cst_add_error(span : Span)
        return unless cst = @cst_data

        # Get parent from stack
        parent = @cst_stack.last? unless @cst_stack.empty?
        cst.add_error(span, parent)
      end
    end
  end
end
