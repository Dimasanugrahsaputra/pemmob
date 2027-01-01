<?php
namespace App\Filament\Resources\Kategoris\Pages;
use App\Filament\Resources\Kategoris\KategoriResource;
use Filament\Resources\Pages\ManageRecords;
use Filament\Actions\CreateAction;
class ManageKategoris extends ManageRecords
{
    protected static string $resource = KategoriResource::class;
    protected function getHeaderActions(): array { return [CreateAction::make()]; }
}
