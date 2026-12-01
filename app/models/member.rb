class Member < ApplicationRecord
  include Translatable

  # Variantes para srcset: la foto original puede venir de cámara y pesar
  # varios MB, y el celular no tiene que bajar eso (CLAUDE.md). Calidad 88 y
  # no 80: son retratos, y el grupo notó que se veían comprimidos. Las fotos
  # que llegan por WhatsApp ya vienen comprimidas: eso no lo arregla esto.
  has_one_attached :photo do |attachable|
    attachable.variant :sm, resize_to_limit: [ 320, 400 ], format: :webp, saver: { quality: 88 }
    attachable.variant :md, resize_to_limit: [ 640, 800 ], format: :webp, saver: { quality: 88 }
    attachable.variant :lg, resize_to_limit: [ 960, 1200 ], format: :webp, saver: { quality: 88 }
  end

  # `rank` es texto libre a pedido del grupo (Investigador/a, Posdoc,
  # Becario/a doctoral, Pasante), no un enum.
  translates :rank, :focus, :bio

  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :conicet_url, :researchgate_url,
            format: { with: %r{\Ahttps?://\S+\z}i }, allow_blank: true
  validates :position, numericality: { only_integer: true }

  scope :ordered, -> { order(:position, :name) }
  scope :synced, -> { where.not(bicyt_id: nil) }

  has_many :publication_candidates, dependent: :nullify

  # El bicyt_id es la llave de la sincronización de publicaciones. Sale del
  # link a la ficha de CONICET que ya se carga en el formulario, así nadie
  # tiene que tipear un número: bicyt.conicet.gov.ar/fichas/persona/<bicyt_id>.
  # La ficha también tiene la forma /fichas/p/<nombre>, sin número: con esa, la
  # persona queda afuera de la sincronización.
  before_validation :set_bicyt_id_from_conicet_url, if: :conicet_url_changed?

  private
    def set_bicyt_id_from_conicet_url
      self.bicyt_id = conicet_url.to_s[%r{bicyt\.conicet\.gov\.ar/fichas/persona/(\d+)}, 1]&.to_i
    end
end
