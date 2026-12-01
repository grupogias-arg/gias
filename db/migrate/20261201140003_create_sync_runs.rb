# Una fila por corrida de la sincronización de publicaciones. El panel muestra
# la última exitosa y avisa si pasaron más de 8 días sin una.
class CreateSyncRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :sync_runs do |t|
      t.string :status, null: false, default: "running"
      t.datetime :started_at, null: false
      t.datetime :finished_at
      t.integer :found_count, null: false, default: 0
      # Artículos que BICYT devolvió por integrante ({ "member_id" => n }). Si
      # alguien que tenía trabajos vuelve con 0, es que cambió el HTML.
      t.jsonb :counts, null: false, default: {}
      t.text :error

      t.timestamps
    end

    add_index :sync_runs, %i[status finished_at]
  end
end
