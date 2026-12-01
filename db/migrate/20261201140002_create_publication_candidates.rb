# Lo que la sincronización encuentra en BICYT y todavía no aprobó nadie. Lo
# descartado se queda (status "dismissed") para no volver a proponerlo.
class CreatePublicationCandidates < ActiveRecord::Migration[8.1]
  def change
    create_table :publication_candidates do |t|
      t.integer :bicyt_id, null: false
      t.references :member, foreign_key: { on_delete: :nullify }
      t.references :publication, foreign_key: { on_delete: :nullify }
      t.string :status, null: false, default: "pending"

      t.string :title, null: false
      t.string :authors
      t.integer :year
      t.integer :month
      t.string :journal
      t.string :publisher
      t.string :handle
      t.string :doi
      t.string :pdf_url

      t.datetime :enriched_at
      t.string :enrich_error

      t.timestamps
    end

    add_index :publication_candidates, :bicyt_id, unique: true
    add_index :publication_candidates, :status
  end
end
