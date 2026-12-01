class Campaign < ApplicationRecord
  include Translatable

  # El grupo dejó 3 fotos por campaña en el Drive (el pedido original hablaba
  # de 2). Es una guía de carga, no un tope duro: no se valida para no bloquear
  # a quien sube el contenido.
  EXPECTED_PHOTOS = 3

  has_many_attached :photos do |attachable|
    attachable.variant :sm, resize_to_limit: [ 480, 360 ], format: :webp, saver: { quality: 80 }
    attachable.variant :md, resize_to_limit: [ 900, 675 ], format: :webp, saver: { quality: 80 }
    attachable.variant :lg, resize_to_limit: [ 1600, 1200 ], format: :webp, saver: { quality: 80 }
  end

  # Lugares extra en el mapa, para las campañas que recorrieron más de una
  # provincia. Se cargan desde el mismo formulario de la campaña.
  has_many :locations, -> { ordered }, class_name: "CampaignLocation", dependent: :destroy, inverse_of: :campaign
  accepts_nested_attributes_for :locations, allow_destroy: true,
                                reject_if: ->(attributes) { attributes.values_at("place", "lat", "lng").all?(&:blank?) }

  translates :name, :description

  validates :name, presence: true
  validates :lat,
            numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 },
            allow_nil: true
  validates :lng,
            numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 },
            allow_nil: true
  validates :days, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :year_start, :year_end,
            numericality: { only_integer: true, greater_than: 1900 }, allow_nil: true
  validate :coordinates_complete
  validate :year_end_not_before_year_start

  scope :mapped, -> { where.not(lat: nil).where.not(lng: nil) }
  scope :recent, -> { order(year_start: :desc, date: :desc, name: :asc) }

  def mappable? = lat.present? && lng.present?

  # Todos los puntos de la campaña en el mapa: el principal y los extra.
  # Cada uno es [lat, lng, lugar].
  def map_points
    points = []
    points << [ lat.to_f, lng.to_f, locality.presence || province ] if mappable?
    locations.each { |location| points << [ location.lat.to_f, location.lng.to_f, location.place ] }
    points
  end

  # Campaña de varios años ("2013–2015"), como las que vinieron del Drive.
  def multi_year? = year_end.present? && year_end != year_start

  private
    # Media coordenada no sirve para el mapa: o van las dos o ninguna.
    def coordinates_complete
      return if lat.blank? == lng.blank?

      errors.add(:base, :incomplete_coordinates)
    end

    def year_end_not_before_year_start
      return if year_start.blank? || year_end.blank?
      return if year_end >= year_start

      errors.add(:year_end, :greater_than_or_equal_to, count: year_start)
    end
end
