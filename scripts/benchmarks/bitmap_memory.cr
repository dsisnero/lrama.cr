# The runner copies this probe into the archived packed revision before compiling.
# Boehm allocator block sizes owned by each container; excludes shared metadata,
# GC bookkeeping, and the common outer array retaining the containers.
require "json"
require "bit_array"
require "../../src/lrama/bitmap"
require "set"

class Hash(K, V)
  def benchmark_storage_bytes : UInt64
    LibGC.size(self.as(Void*)).to_u64 +
      (@entries.null? ? 0_u64 : LibGC.size(@entries.as(Void*)).to_u64) +
      (@indices.null? ? 0_u64 : LibGC.size(@indices.as(Void*)).to_u64)
  end
end

struct Set(T)
  def benchmark_storage_bytes : UInt64
    @hash.benchmark_storage_bytes
  end
end

class Array(T)
  def benchmark_storage_bytes : UInt64
    pointer = to_unsafe
    LibGC.size(self.as(Void*)).to_u64 + (pointer.null? ? 0_u64 : LibGC.size(pointer.as(Void*)).to_u64)
  end
end

struct BitArray
  def benchmark_storage_bytes : UInt64
    LibGC.size(@bits.as(Void*)).to_u64
  end
end

class Lrama::Bitmap::Bitmap
  def benchmark_storage_bytes : UInt64
    LibGC.size(self.as(Void*)).to_u64 + @words.benchmark_storage_bytes
  end
end

{"dense1024" => (0...1024).to_a, "sparse1024" => [0, 31, 64, 511, 1023], "singleton100000" => [100_000]}.each do |name, positions|
  original = Set(Int32).new
  positions.each { |position| original << position }
  packed = Lrama::Bitmap.from_array(positions)
  bit_array = BitArray.new(positions.max + 1)
  positions.each { |position| bit_array[position] = true }
  raise "membership mismatch" unless packed.to_a == original.to_a.sort! && packed.to_a.all? { |position| bit_array[position] }
  puts({scenario: name, members: positions.size, set_bytes: original.benchmark_storage_bytes, packed_bytes: packed.benchmark_storage_bytes, bit_array_buffer_bytes: bit_array.benchmark_storage_bytes}.to_json)
end
