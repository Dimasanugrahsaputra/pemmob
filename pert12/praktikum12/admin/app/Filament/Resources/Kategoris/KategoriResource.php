<?php
namespace App\Filament\Resources\Kategoris;
use App\Models\Kategori;
use App\Filament\Resources\Kategoris\Pages\ManageKategoris;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Tables\Table;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Actions\EditAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\BulkAction;
use Filament\Notifications\Notification;
use Illuminate\Database\Eloquent\Collection;

class KategoriResource extends Resource
{
    protected static ?string $model = Kategori::class;
    protected static ?string $modelLabel = 'Kategori';
    protected static ?string $pluralModelLabel = 'Kategori';
    public static function getPages(): array { return ['index' => ManageKategoris::route('/')]; }
    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')->required()->maxLength(30)->unique(ignoreRecord: true),
            TextInput::make('urutan')->numeric()->integer()->minValue(0)->default(0)->required(),
            Toggle::make('aktif')->default(true),
        ]);
    }
    public static function table(Table $table): Table
    {
        return $table->defaultSort('urutan')->reorderable('urutan')->columns([
            TextColumn::make('nama')->searchable(),
            TextColumn::make('urutan')->sortable(),
            ToggleColumn::make('aktif'),
            TextColumn::make('kegiatan_count')->counts('kegiatan')->label('Dipakai')->suffix(' kegiatan'),
        ])->recordActions([
            EditAction::make(),
            DeleteAction::make()->hidden(fn (Kategori $record): bool => $record->kegiatan()->exists())
                ->before(function (DeleteAction $action, Kategori $record): void {
                    if ($record->kegiatan()->exists()) {
                        Notification::make()->title('Kategori masih dipakai')->danger()->send();
                        $action->halt();
                    }
                }),
        ])->toolbarActions([
            BulkAction::make('nonaktifkan')->label('Nonaktifkan kategori')->requiresConfirmation()
                ->action(fn (Collection $records) => $records->each(fn (Kategori $record) => $record->update(['aktif'=>false])))
                ->deselectRecordsAfterCompletion(),
        ]);
    }
}
