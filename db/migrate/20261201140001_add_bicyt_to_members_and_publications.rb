# Sincronización de publicaciones con BICYT (CLAUDE.md, "Sincronización
# automática"). El bicyt_id del integrante es la llave: sale del link de su
# ficha de CONICET, que ya está cargado en conicet_url.
class AddBicytToMembersAndPublications < ActiveRecord::Migration[8.1]
  def up
    add_column :members, :bicyt_id, :integer
    add_index :members, :bicyt_id, unique: true

    add_column :publications, :bicyt_id, :integer
    add_column :publications, :source, :string, null: false, default: "manual"
    # PDF alojado por CONICET Digital, solo si el registro dice openAccess.
    # Distinto del `pdf` adjunto, que es un archivo subido por el grupo.
    add_column :publications, :pdf_url, :string
    add_index :publications, :bicyt_id, unique: true

    execute <<~SQL
      UPDATE members
      SET bicyt_id = substring(conicet_url from '/fichas/persona/([0-9]+)')::integer
      WHERE conicet_url ~ '/fichas/persona/[0-9]+'
    SQL
  end

  def down
    remove_column :publications, :pdf_url
    remove_column :publications, :source
    remove_column :publications, :bicyt_id
    remove_column :members, :bicyt_id
  end
end
