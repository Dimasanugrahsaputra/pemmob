from alembic import op
import sqlalchemy as sa

revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None
KATEGORI_AWAL = ["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"]

def upgrade():
    kategori = op.create_table(
        "kategori",
        sa.Column("id", sa.Integer(), primary_key=True),
        sa.Column("nama", sa.String(30), nullable=False, unique=True),
        sa.Column("urutan", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("aktif", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_at", sa.DateTime(), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(), nullable=False, server_default=sa.func.now()),
    )
    op.bulk_insert(kategori, [{"nama": n, "urutan": i+1} for i,n in enumerate(KATEGORI_AWAL)])
    # Pertahankan nama lama yang mungkin tidak termasuk daftar bawaan.
    op.execute("INSERT INTO kategori (nama, urutan, aktif) SELECT DISTINCT k.kategori, 99, 0 FROM kegiatan k LEFT JOIN kategori c ON c.nama=k.kategori WHERE k.tipe='pengeluaran' AND c.id IS NULL")
    op.add_column("kegiatan", sa.Column("kategori_id", sa.Integer(), nullable=True))
    op.create_index("ix_kegiatan_kategori_id", "kegiatan", ["kategori_id"])
    op.create_foreign_key("fk_kegiatan_kategori", "kegiatan", "kategori", ["kategori_id"], ["id"], ondelete="RESTRICT")
    op.execute("UPDATE kegiatan k JOIN kategori c ON c.nama=k.kategori SET k.kategori_id=c.id WHERE k.tipe='pengeluaran'")
    op.drop_column("kegiatan", "kategori")

def downgrade():
    op.add_column("kegiatan", sa.Column("kategori", sa.String(30), nullable=False, server_default="-"))
    op.execute("UPDATE kegiatan k JOIN kategori c ON c.id=k.kategori_id SET k.kategori=c.nama")
    op.drop_constraint("fk_kegiatan_kategori", "kegiatan", type_="foreignkey")
    op.drop_index("ix_kegiatan_kategori_id", table_name="kegiatan")
    op.drop_column("kegiatan", "kategori_id")
    op.drop_table("kategori")
