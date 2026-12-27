module Lrama
  # Lookahead closure shared by unmerged generation and PSLR path comparison.
  module Lr1Closure
    alias Lookaheads = Hash(State::Item, Array(Grammar::Symbol))
    alias Signature = Array(Tuple(Int32, Int32, Array(Int32)))

    def self.number(symbol : Grammar::Symbol) : Int32
      symbol.number || raise "LR(1) symbol number missing"
    end

    def self.signature(kernel : Lookaheads) : Signature
      kernel.map do |item, lookaheads|
        {item.rule_id, item.position, lookaheads.map { |symbol| number(symbol) }.sort!}
      end.sort_by! { |entry| {entry[0], entry[1]} }
    end

    def self.compute(grammar : Grammar, kernel : Lookaheads) : Lookaheads
      items = kernel.dup
      pending = kernel.keys
      index = 0
      while index < pending.size
        item = pending[index]
        index += 1
        symbol = item.next_sym
        next if symbol.nil? || symbol.term?
        lookaheads = [] of Grammar::Symbol
        nullable = true
        item.symbols_after_transition.each do |following|
          lookaheads |= following.first_set.to_a
          unless following.nullable
            nullable = false
            break
          end
        end
        lookaheads |= items[item] if nullable
        grammar.find_rules_by_symbol!(symbol).each do |rule|
          child = State::Item.new(rule, 0)
          old = items[child]?
          combined = (old || [] of Grammar::Symbol) | lookaheads
          next if old && old == combined
          items[child] = combined.sort_by! { |term| number(term) }
          pending << child
        end
      end
      items
    end
  end
end
