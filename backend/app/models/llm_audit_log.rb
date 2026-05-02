# Single audit row per outbound LLM call.
# Privacy: NEVER store raw values, raw prompts, or model output here — only
# metadata (latency, tokens, status). The prompt_hash is a digest used to detect
# duplicate calls and invalidate caches when prompts change.
class LLMAuditLog < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :report, optional: true

  KINDS    = %w[analyze chat image stub].freeze
  STATUSES = %w[success stub error timeout].freeze

  validates :kind,   inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
end
