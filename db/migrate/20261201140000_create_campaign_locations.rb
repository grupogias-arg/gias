# Lugares extra de una campaña. Varias campañas recorrieron más de una
# provincia (Chaco y Santa Fe; Jujuy, Tucumán, Salta y Santiago del Estero) y
# el grupo pidió que cada provincia tenga su punto en el mapa, todos llevando a
# la misma ficha. El punto principal sigue en campaigns.lat/lng.
class CreateCampaignLocations < ActiveRecord::Migration[8.1]
  def change
    create_table :campaign_locations do |t|
      t.references :campaign, null: false, foreign_key: true
      t.string :place
      t.decimal :lat, precision: 9, scale: 6, null: false
      t.decimal :lng, precision: 9, scale: 6, null: false
      t.timestamps
    end
  end
end
