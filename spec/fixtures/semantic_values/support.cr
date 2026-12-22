class SVNode
  property n : Int32
  getter label : String
  getter children : Array(SVNode)
  property shifts : Int32 = 0
  property reductions : Int32 = 0

  def initialize(@label : String, @n : Int32 = 0, @children = [] of SVNode)
  end

  def self.number(n : Int32)
    new(n.to_s, n)
  end

  def dump : String
    children.empty? ? label : "(" + label + " " + children.map(&.dump).join(" ") + ")"
  end
end

struct SVBox
  getter n : Int32

  def initialize(@n : Int32)
  end
end

module SVScoped
  alias Payload = SVNode
end

def sv_shift(seed : SVNode, bias : Int32)
  seed.shifts += 1
end

def sv_reduce(length : Int32, seed : SVNode, bias : Int32)
  seed.reductions += 1
end

class SVObjectLexer(V)
  include Lrama::Runtime::TypedLexer(V)

  def initialize(@input : String, @num : Int32)
    @position = 0
  end

  def next_token : Lrama::Runtime::TypedToken(V)
    return Lrama::Runtime::TypedToken(V).new(0) if @position == @input.size
    start = @position
    @position += 1
    value = SVNode.number(@input[start].to_i)
    location = Lrama::Runtime::Location.new(1, start + 1, 1, @position + 1)
    Lrama::Runtime::TypedToken(V).new(@num, value, location)
  end
end
