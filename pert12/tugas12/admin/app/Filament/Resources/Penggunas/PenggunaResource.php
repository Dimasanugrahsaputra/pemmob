<?php
namespace App\Filament\Resources\Penggunas;
use App\Models\Pengguna;
use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Table;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Actions\EditAction;
use Filament\Actions\DeleteAction;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Filters\Filter;
use Illuminate\Database\Eloquent\Builder;

class PenggunaResource extends Resource
{
    protected static ?string $model = Pengguna::class;
    protected static ?string $modelLabel = 'Pengguna';
    protected static ?string $pluralModelLabel = 'Pengguna';
    public static function getPages(): array { return ['index' => ManagePenggunas::route('/')]; }
    public static function canCreate(): bool { return false; }
    public static function canDelete(\Illuminate\Database\Eloquent\Model $record): bool { return false; }
    public static function canDeleteAny(): bool { return false; }
    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')->required()->maxLength(100),
            TextInput::make('email')->disabled()->dehydrated(false),
            TextInput::make('target_harian')->numeric()->integer()->minValue(0)->maxValue(10000000)->required(),
            Toggle::make('aktif'),
        ]);
    }
    public static function table(Table $table): Table
    {
        return $table->columns([
            TextColumn::make('nama')->searchable(),
            TextColumn::make('email')->searchable(),
            TextColumn::make('target_harian')->label('Target harian')->money('IDR', locale: 'id', decimalPlaces: 0),
            TextColumn::make('kegiatan_count')->counts('kegiatan')->label('Jumlah kegiatan'),
            TextColumn::make('kegiatan_sum_nominal')->sum(['kegiatan' => fn (Builder $query) => $query->where('tipe', 'pengeluaran')], 'nominal')->default(0)->label('Total pengeluaran')->money('IDR', locale: 'id', decimalPlaces: 0),
            ToggleColumn::make('aktif'),
            TextColumn::make('created_at')->label('Tanggal daftar')->dateTime(),
        ])->filters([
            TernaryFilter::make('aktif'),
            Filter::make('email')->schema([TextInput::make('email')->label('Cari email')])
                ->query(fn (Builder $query, array $data): Builder => $query->when(filled($data['email'] ?? null), fn (Builder $q) => $q->where('email', 'like', '%'.$data['email'].'%'))),
        ])->recordActions([EditAction::make()]);
    }
}
