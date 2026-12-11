require "./conflict_counts"

class Lrama::States
  def materialize_for_spec(bitmap : Bitmap::Bitmap)
    bitmap_to_terms(bitmap)
  end

  def materialization_cache_ids_for_spec
    @bitmap_to_terms_cache.transform_values(&.object_id)
  end

  def rebuild_lookaheads_for_spec
    clear_look_ahead_sets
    compute_look_ahead_sets
  end
end
