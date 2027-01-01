<?php
namespace App\Filament\Resources\Kegiatans;
use App\Models\Kegiatan;
use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Table;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Actions\EditAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\ViewAction;
use Filament\Infolists\Components\TextEntry;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Filters\SelectFilter;

class KegiatanResource extends Resource
{
    protected static ?string $model = Kegiatan::class;
    protected static ?string $modelLabel = 'Kegiatan';
    protected static ?string $pluralModelLabel = 'Kegiatan';
    public static function getPages(): array { return ['index' => ManageKegiatans::route('/')]; }
    private const TIPE = ['tanpa'=>'Tanpa uang', 'pemasukan'=>'Pemasukan', 'pengeluaran'=>'Pengeluaran'];
    public static function canCreate(): bool { return false; }
    public static function canEdit(\Illuminate\Database\Eloquent\Model $record): bool { return false; }
    public static function infolist(Schema $schema): Schema
    {
        return $schema->components([
            TextEntry::make('judul'), TextEntry::make('pengguna.nama')->label('Pengguna'),
            TextEntry::make('tanggal')->date(), TextEntry::make('tipe'),
            TextEntry::make('nominal')->money('IDR', locale: 'id', decimalPlaces: 0),
            TextEntry::make('kategori.nama')->label('Kategori')->placeholder('-'),
            TextEntry::make('selesai')->formatStateUsing(fn ($state) => $state ? 'Ya' : 'Tidak'),
        ]);
    }
    public static function table(Table $table): Table
    {
        return $table->defaultSort('tanggal','desc')->columns([
            TextColumn::make('tanggal')->date('d M Y')->sortable(),
            TextColumn::make('judul')->searchable(),
            TextColumn::make('pengguna.nama')->label('Pengguna')->searchable(),
            TextColumn::make('tipe')->badge()->formatStateUsing(fn (string $state): string => self::TIPE[$state])
                ->color(fn (string $state): string => match ($state) { 'pemasukan'=>'success','pengeluaran'=>'danger',default=>'gray' }),
            TextColumn::make('nominal')->money('IDR', locale: 'id', decimalPlaces: 0)->sortable(),
            TextColumn::make('kategori.nama')->label('Kategori')->placeholder('-'),
            IconColumn::make('selesai')->boolean(),
        ])->filters([SelectFilter::make('tipe')->options(self::TIPE)])
            ->recordActions([ViewAction::make(), DeleteAction::make()]);
    }
}
