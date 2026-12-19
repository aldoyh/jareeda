<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use SimpleXMLElement;
use TypiCMS\Modules\News\Models\News;

// Imports items from a Bahrain News Agency RSS file into the News module.
// The feed must be downloaded beforehand (BNA blocks some server IPs).
class ImportBnaNews extends Command
{
    protected $signature = 'news:import-bna {file : Path to a BNA RSS XML file}';

    protected $description = 'Import Bahrain News Agency RSS items as published Arabic news';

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

        $created = 0;
        $skipped = 0;

        foreach ($xml->channel->item as $item) {
            $link = trim((string) $item->link);
            $title = trim((string) $item->title);

            if ($link === '' || $title === '') {
                $skipped++;

                continue;
            }

            // Stable slug from the article link, so re-runs do not duplicate articles.
            $slug = 'bna-'.substr(md5($link), 0, 16);

            if (News::query()->where('slug->ar', $slug)->exists()) {
                $skipped++;

                continue;
            }

            $summary = trim(strip_tags((string) $item->description));
            $date = Carbon::parse((string) $item->pubDate)->format('Y-m-d');

            News::create([
                'date' => $date,
                'status' => ['ar' => 1],
                'title' => ['ar' => $title],
                'slug' => ['ar' => $slug],
                'summary' => ['ar' => Str::limit($summary, 300)],
                'body' => ['ar' => '<p>'.e($summary).'</p><p><a href="'.e($link).'" rel="noopener">Source: Bahrain News Agency</a></p>'],
            ]);

            $created++;
        }

        $this->info("Imported {$created} articles, skipped {$skipped}.");

        return self::SUCCESS;
    }
}
