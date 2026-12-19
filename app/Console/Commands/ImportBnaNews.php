<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use SimpleXMLElement;

// Imports items from a Bahrain News Agency RSS file into the `news` table used by routes/web.php.
// BNA blocks some server IPs, so the feed is downloaded elsewhere and passed in as a file.
class ImportBnaNews extends Command
{
    protected $signature = 'news:import-bna {file : Path to a BNA RSS XML file} {--locale=ar : Language code stored with each article}';

    protected $description = 'Import Bahrain News Agency RSS items as published news articles';

    public function handle(): int
    {
        $file = (string) $this->argument('file');

        if (! is_readable($file)) {
            $this->error("Feed file not readable: {$file}");

            return self::FAILURE;
        }

        $xml = @simplexml_load_file($file, SimpleXMLElement::class, LIBXML_NOCDATA);

        if ($xml === false || ! isset($xml->channel->item)) {
            $this->error('Could not parse RSS feed.');

            return self::FAILURE;
        }

        $language = (string) $this->option('locale');
        $created = 0;
        $skipped = 0;

        foreach ($xml->channel->item as $item) {
            $link = trim((string) $item->link);
            $title = trim((string) $item->title);

            if ($link === '' || $title === '') {
                $skipped++;

                continue;
            }

            $hash = md5($link);

            if (DB::table('news')->where('source_hash', $hash)->exists()) {
                $skipped++;

                continue;
            }

            $excerpt = Str::limit(trim(strip_tags((string) $item->description)), 500);

            DB::table('news')->insert([
                'language' => $language,
                'title' => Str::limit($title, 500, ''),
                'source' => 'Bahrain News Agency',
                'excerpt' => $excerpt,
                'url' => $link,
                'source_hash' => $hash,
                'published_at' => Carbon::parse((string) $item->pubDate)->toDateTimeString(),
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            $created++;
        }

        $this->info("Imported {$created} articles, skipped {$skipped}.");

        return self::SUCCESS;
    }
}
