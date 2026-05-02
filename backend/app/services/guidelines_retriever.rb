# Lightweight RAG retriever over GuidelinesCorpus.
#
# Why not a real vector DB? For a curated corpus of ~12 chunks, simple
# keyword/marker matching is more reliable than embeddings, avoids an extra
# service dependency, and is trivially auditable — important for healthcare.
# When the corpus grows past ~100 chunks, swap this for pgvector or sqlite-vss.
class GuidelinesRetriever
  TOP_K = 4

  # marker_keys: list of marker strings the user has data for (e.g. ["hba1c", "ldl"])
  # query_text:  free text from the user (chat message) — optional
  # focus_status: array of {marker: ..., status: "high|low|normal"} — abnormal markers
  #               are weighted higher
  def self.retrieve(marker_keys: [], query_text: nil, focus_status: [], top_k: TOP_K)
    abnormal_markers = focus_status.select { |o| %w[high low].include?(o[:status]) }.map { |o| o[:marker].to_s }
    text_terms = query_text.to_s.downcase.scan(/[a-z0-9]+/)

    scored = GuidelinesCorpus::CHUNKS.map do |c|
      score = 0
      score += 4 if (c[:markers] & abnormal_markers).any?
      score += 2 if (c[:markers] & marker_keys.map(&:to_s)).any?
      score += (c[:keywords] & text_terms).size
      [c, score]
    end

    scored.select { |(_, s)| s.positive? }
          .sort_by { |(_, s)| -s }
          .first(top_k)
          .map { |(c, _)| { source: c[:source], text: c[:text] } }
  end
end
