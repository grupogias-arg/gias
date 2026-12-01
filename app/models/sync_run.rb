# Una corrida de la sincronización de publicaciones (SyncPublicationsJob). No
# hay mails hasta la etapa 2: el panel muestra la última corrida exitosa y avisa
# si pasaron más de STALE_AFTER sin una (CLAUDE.md).
class SyncRun < ApplicationRecord
  STATUSES = %w[running succeeded failed].freeze
  # Corre los días 1 y 15: entre el 15 y el 1 pueden pasar hasta 17 días.
  STALE_AFTER = 18.days

  enum :status, STATUSES.index_by(&:itself), validate: true

  scope :latest_first, -> { order(started_at: :desc) }

  def self.last_success = succeeded.order(finished_at: :desc).first
  def self.last_run = latest_first.first

  # Se cuenta desde la última corrida exitosa o, si nunca hubo una, desde la
  # primera: recién instalado, o fallando hace un día, todavía no se avisa.
  def self.stale?
    since = last_success&.finished_at || minimum(:started_at)
    since.present? && since < STALE_AFTER.ago
  end
end
