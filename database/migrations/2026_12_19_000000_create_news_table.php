<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('news', function (Blueprint $table): void {
            $table->id();
            $table->string('language', 5)->index();
            $table->string('title', 500);
            $table->string('source', 120)->nullable();
            $table->text('excerpt')->nullable();
            $table->text('url');
            $table->char('source_hash', 32)->unique();
            $table->dateTime('published_at')->nullable()->index();
            $table->string('image')->nullable();
            $table->string('image_alt')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('news');
    }
};
