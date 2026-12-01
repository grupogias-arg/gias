# Lugar extra de una campaña en el mapa (ver la migración). El punto principal
# sigue en la campaña misma; estos se suman y llevan a la misma ficha.
class CampaignLocation < ApplicationRecord
  belongs_to :campaign

  validates :lat, presence: true,
                  numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 }
  validates :lng, presence: true,
                  numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }

  scope :ordered, -> { order(:id) }
end
