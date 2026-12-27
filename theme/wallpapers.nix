# Curated collections, pinned by commit and hash and fetched at build time; each lands in ~/Pictures/Wallpapers/<set>.
{ fetchurl }:
let
  collection =
    { repo, rev }:
    map (
      {
        name,
        path,
        hash,
      }:
      {
        inherit name;
        path = fetchurl {
          inherit name hash;
          url = "https://raw.githubusercontent.com/${repo}/${rev}/${
            builtins.replaceStrings [ " " "@" ] [ "%20" "%40" ] path
          }";
        };
      }
    );
in
{
  gruvbox =
    collection
      {
        repo = "AngelJumbo/gruvbox-wallpapers";
        rev = "6aa74cbd65973e1a2a8695e83a58ce3ea634dd5e";
      }
      [
        {
          name = "pixel-watermill.png";
          path = "wallpapers/pixelart/dock.png";
          hash = "sha256-t+leCHSupUwK8q/bGXb3OJpf0SuEkFxX27tlFo8Gxv8=";
        }
        {
          name = "pixel-castle.png";
          path = "wallpapers/pixelart/gruvbox_image40.png";
          hash = "sha256-hCo7ogKzdfqVqmP+gCNRIiHdKIzbFkYy8pnoO8EnHoQ=";
        }
        {
          name = "pixel-village.png";
          path = "wallpapers/pixelart/light/jmw327@x.com-2020_11_04-store_front.png";
          hash = "sha256-41EXn5ayc6n1Zb1DCUAWxZSwWXWrJGeoQ8Q/AqMqSq4=";
        }
        {
          name = "pixel-waterfall.png";
          path = "wallpapers/pixelart/secluded-grove-pixel.png";
          hash = "sha256-x0S/gHRVjzsDMA/Jx6ESZ3TXpy6AbhXrNeG2Z2Sc5bo=";
        }
        {
          name = "pixel-city.jpg";
          path = "wallpapers/pixelart/brown_city_planet_w.jpg";
          hash = "sha256-tkxERnTqxHRYHnroMUh09+VdXRpOZse/Ualot76XEFc=";
        }
        {
          name = "painting-landscape.jpg";
          path = "wallpapers/painting/idyllic-procession.jpg";
          hash = "sha256-vgrnMmOl62lBb7E1R4JqYIBoWaoxuwMQU6/HPeYKVcU=";
        }
        {
          name = "painting-flowers.jpg";
          path = "wallpapers/painting/flower-basket.jpg";
          hash = "sha256-5hiPxQmzM28fIuCXMowpveYE52yWUJLeaaWGH6NYdZg=";
        }
        {
          name = "painting-cat.png";
          path = "wallpapers/painting/Cat_at_Play.png";
          hash = "sha256-pFFYagvEGPGDMu+avQHCor7khf63lyeCKTnRkRxR1w0=";
        }
        {
          name = "minimal-moon.png";
          path = "wallpapers/minimalistic/moon.png";
          hash = "sha256-ABLA7IjkroM29nRD0J6LiBSoKJ6ebrs4L5gAlnog9vc=";
        }
        {
          name = "minimal-rocket.png";
          path = "wallpapers/minimalistic/rocket.png";
          hash = "sha256-26dqbsQZTcnyQCHSoWZaXkY9Dhko1UugqpYewvNvrd4=";
        }
        {
          name = "photo-autumn-canopy.jpg";
          path = "wallpapers/photography/clay-banks-Jya99orvzSE.jpg";
          hash = "sha256-6Vz6RmR0tQTCXcrgZaGzlpU2qBl7/AqLdo1EdiiUhIY=";
        }
        {
          name = "photo-moss-forest.png";
          path = "wallpapers/photography/forest-moss.png";
          hash = "sha256-ukaVOWQhHVK+RqiaPXqVpHB4fkGVqb++ecsgKDGW/go=";
        }
        {
          name = "photo-foggy-road.jpg";
          path = "wallpapers/photography/road-3.jpg";
          hash = "sha256-RbcFIEdLqrUZOp2Qz2o9x4Qfu68tMBSyvHB39L3tFKo=";
        }
        {
          name = "photo-rocky-coast.jpg";
          path = "wallpapers/photography/sea.jpg";
          hash = "sha256-UdQAUsG12XaZvP3CxfvjW20Xfna7GUqu1+SKZufGqik=";
        }
        {
          name = "render-steampunk-tower.jpg";
          path = "wallpapers/mix/future-town.jpg";
          hash = "sha256-hFE7SVkYHsukkyA2i3a92h2vifh+2Se5MMayUQd+CWU=";
        }
        {
          name = "painting-chrysanthemum.jpg";
          path = "wallpapers/mix/flower.jpg";
          hash = "sha256-OZQtlt28JfWFCyEPnRhbMTl7CKMGJ+yepRaUgKJN2xg=";
        }
        {
          name = "photo-sparrow.jpg";
          path = "wallpapers/photography/kateryna-sheliuk-efMADvDQvEg.jpg";
          hash = "sha256-W+yVpOfjbDyn3otoeVzVBBLfUBPSd/G4gxfagdLrKNk=";
        }
        {
          name = "pixel-pacman.png";
          path = "wallpapers/pixelart/gruvbox-pacman-full.png";
          hash = "sha256-Tl5PpQbXc0Kp2nfjR2xwgxY3qF6svvw5rUBW9A3vboo=";
        }
        {
          name = "pixel-pacman-ghosts.png";
          path = "wallpapers/pixelart/gruvbox-pacman-ghosts.png";
          hash = "sha256-JlLVPXGZkEe2VkZ0yhAUk86OXvWgqWFBqtENd1QC7G0=";
        }
        {
          name = "pixel-temple.png";
          path = "wallpapers/pixelart/gruvbox_image44.png";
          hash = "sha256-oehwYwa0oGZmvc7zZ5vEju2F/swRITuAO6CzrP89jgY=";
        }
        {
          name = "pixel-night-falls.png";
          path = "wallpapers/pixelart/gruvbox_image55.png";
          hash = "sha256-lgZbAAWTimybsBD+2ZsS/jwKtyPbQ1QCgt/82RDIHug=";
        }
        {
          name = "pixel-grove.png";
          path = "wallpapers/pixelart/secluded-grove-pixel.png";
          hash = "sha256-x0S/gHRVjzsDMA/Jx6ESZ3TXpy6AbhXrNeG2Z2Sc5bo=";
        }
      ];

  everforest =
    collection
      {
        repo = "Apeiros-46B/everforest-walls";
        rev = "8f538b4e34a880748a471dc4c7aade6e29982417";
      }
      [
        {
          name = "fog-forest.png";
          path = "nature/fog_forest_1.png";
          hash = "sha256-wQxWI0FNc37mvRO4zV123NXG50XOO6qKv7J8IKIxgmo=";
        }
        {
          name = "foggy-valley.png";
          path = "nature/foggy_valley_1.png";
          hash = "sha256-oITmiwYhRQWaq3Z0yFJJP5qmNTJOZ6dMEAQlk26+480=";
        }
        {
          name = "green-forest.png";
          path = "nature/green_forest_1.png";
          hash = "sha256-sAmCP7zURyFaJBkO2aABS2MzomXx0QRs5xN9ExMQOHg=";
        }
        {
          name = "mist-forest.png";
          path = "nature/mist_forest_1.png";
          hash = "sha256-tGudS0BU83wbBEDCBrXWk7arkce8Bf0u+fUE3cTBYZ0=";
        }
        {
          name = "lake-trees.jpg";
          path = "nature/lake_trees.jpg";
          hash = "sha256-Ea166A/CtNMaPjSUNEMpEtrM3BgUS6uzU29CTBTxWrs=";
        }
        {
          name = "waterfall.png";
          path = "nature/waterfall_1.png";
          hash = "sha256-SnBIaQBf2PDMunl01NwonFjbCfbLKNdrtMaKSyxj6qk=";
        }
        {
          name = "polyscape.png";
          path = "nature/polyscape_1.png";
          hash = "sha256-VxLvKM1oPI0hwquKUvwC6ODuDWCrMMi7Okd0vzUrGto=";
        }
        {
          name = "forest-stairs.jpg";
          path = "nature/forest_stairs.jpg";
          hash = "sha256-nyVKnTJB50e1BOxj76yd32fj9+yU8b75C8i+xNrK+UQ=";
        }
        {
          name = "succulent.png";
          path = "close_up/succulent.png";
          hash = "sha256-13VW7HVi7sNoVQohZTjZTt8JwDOd5gHRcdLKP7fBKBU=";
        }
        {
          name = "japanese-store.jpg";
          path = "other/japanese_store.jpg";
          hash = "sha256-enPZyV447Iy0cCiOAMSdavN4V/JRRrcpw8ef2TkYA2A=";
        }
        {
          name = "streetlights.png";
          path = "other/streetlights_1.png";
          hash = "sha256-pFeROvO13rpBNOQ7jjeKOITLig/XbPNxRZiPOCupCMI=";
        }
        {
          name = "rocky-beach.png";
          path = "nature/rocky_beach_1.png";
          hash = "sha256-LlmwfqTkxdyJiH+3dafZW2cWdOxEPQQ2JOQWTYL5Um4=";
        }
      ];

  catppuccin =
    collection
      {
        repo = "orangci/walls-catppuccin-mocha";
        rev = "7bfdf10d16ad3a689f9f0cf3a0930da3d1a245a8";
      }
      [
        {
          name = "sakura-trees-over-river.jpg";
          path = "sakura-trees-over-river.jpg";
          hash = "sha256-kEWjWdJ3xPBvK870TT9bw+U9JaTYr8+SA5DIDGe0Unc=";
        }
        {
          name = "mountain-range.jpg";
          path = "mountain-range.jpg";
          hash = "sha256-N1UgYq/hsBErCOYtNp/iza8MBD5RhLZy8aQDuMPoRQs=";
        }
        {
          name = "grandfather-tree.jpg";
          path = "grandfather-tree.jpg";
          hash = "sha256-OGKyTty7pCPGT+8I2/PEQ2trR+9qsJczybEtK/Fg6tM=";
        }
        {
          name = "nature-valley-1.jpg";
          path = "nature-valley-1.jpg";
          hash = "sha256-lzt56qpcQeU7qkSRcDwfnom1rX4cIcqu3T0vOJgGi08=";
        }
        {
          name = "nature-valley-2.jpg";
          path = "nature-valley-2.jpg";
          hash = "sha256-fR6lzA0CNXncnkixKPDtRHAMG0kLHdc6xQpX8VQxoGY=";
        }
        {
          name = "deer-glade.jpg";
          path = "deer-glade.jpg";
          hash = "sha256-f3TayvXJX1GTWzcuW29ACddAnkamBgPn8Y3ixWABFnA=";
        }
        {
          name = "temple.jpg";
          path = "temple.jpg";
          hash = "sha256-5MQPPxIZGhoaIrqb0r/oCQltn+2psDQGRc+T8KHdvXU=";
        }
        {
          name = "river-city.jpg";
          path = "river-city.jpg";
          hash = "sha256-YK+PDwhdDSHedZpQuBy1RoXLRZ/TkNDpXgEn2lnYjyE=";
        }
        {
          name = "rooftops.jpg";
          path = "rooftops.jpg";
          hash = "sha256-r9DXTiR9WVFthJgPosvys1s1O/3FQI3bfT0KGKNMxDA=";
        }
        {
          name = "dark-forest.jpg";
          path = "dark-forest.jpg";
          hash = "sha256-zVYqyWct3jwj98v5+agb4et6Su4W8PvarkcZIeEY+V4=";
        }
        {
          name = "misty-boat.jpg";
          path = "misty-boat.jpg";
          hash = "sha256-mLKyJz+WnJ7AIkAaYCHqFb19a6fqi0tLvHOFRFjNQpQ=";
        }
        {
          name = "lighthouse.jpg";
          path = "lighthouse.jpg";
          hash = "sha256-Xmr6GLidwB6bFtadlDlmoxRlpE6PNPG/GACk7G/h3eo=";
        }
        {
          name = "train-station.jpg";
          path = "train-station.jpg";
          hash = "sha256-GrhWkaLU+moTX0SWvZltuWJhQV8sMHknTwuS8YOLQH0=";
        }
        {
          name = "cabin.png";
          path = "cabin.png";
          hash = "sha256-YBxOxmwp2k0NfzXoIcXN3epVScFnjxvfMCm9s2CfgPM=";
        }
        {
          name = "japan-alley.png";
          path = "japan-alley.png";
          hash = "sha256-B3rNnOty/YcMNVmDA+TpxDMgaKSlGs66PC7kTDk/n8M=";
        }
        {
          name = "space-piano.png";
          path = "space-piano.png";
          hash = "sha256-lXUtaMTO4cW/3/TkeoaBomjNQQ5yXxzaL5SnHGYq4Lw=";
        }
        {
          name = "horizon.jpg";
          path = "horizon.jpg";
          hash = "sha256-1oPjDGIyGw3vjGAi6b5Xk+aW37mQQqpaxLfoU6Z1BiU=";
        }
        {
          name = "lake-mirror.jpg";
          path = "touhou-lake.jpg";
          hash = "sha256-/jU+mqCRd4i2U9bIlCkMVpQRmDAaDDKELqIOdPS6mYY=";
        }
        {
          name = "sunset.jpg";
          path = "sunset.jpg";
          hash = "sha256-6bo6lW7gCl4/OOhGpjUYAQ4cvmvyWEiMvUV/1A605tg=";
        }
        {
          name = "serenity.jpg";
          path = "serenity.jpg";
          hash = "sha256-WUoSbLVChOzH5402m7j4eWFcwDujtmdNSM74a/I2/fM=";
        }
        {
          name = "bluehour.jpg";
          path = "bluehour.jpg";
          hash = "sha256-vBc8qg+vYx8W6Kc09CVgo/i4PI71QpBH4r3lvfeJXSw=";
        }
        {
          name = "cottages-river.png";
          path = "cottages-river.png";
          hash = "sha256-wDkiDMXAPJltKgBVuRstAOX93vwlHA4ePx7mBoQHM8M=";
        }
        {
          name = "eclipse.jpg";
          path = "eclipse.jpg";
          hash = "sha256-KAb+BJL8uffoP37QhHfuN4nhdakH2dFTduqsCrg94Wk=";
        }
        {
          name = "city-horizon.jpg";
          path = "city-horizon.jpg";
          hash = "sha256-aZglwtUfzs3P2BA5CIxLdVjOU5ZVGYlxLvmjhIBDgNU=";
        }
        {
          name = "railroad-horizon.png";
          path = "railroad-horizon.png";
          hash = "sha256-lofXjiJEl1zHNqZzB4UuaocFQYjKz4Guc2c7PfSYaRg=";
        }
        {
          name = "purple-horizon.jpg";
          path = "purple-horizon.jpg";
          hash = "sha256-in1Ti8JE51FlfcGsRes86e4AmeZ+4XE2o6s8sKracXI=";
        }
        {
          name = "gentlemen-sunset.png";
          path = "gentlemen-sunset.png";
          hash = "sha256-oEZfjtdgqsmfp46CSNkj3RikPJBxc/9E+N2HtK+TqCw=";
        }
        {
          name = "beach.jpg";
          path = "beach.jpg";
          hash = "sha256-BjO5hrob2sGdLh6aQcf61rouTFAI8D5ZUMpsyc3DPmk=";
        }
        {
          name = "galaxy-waves.jpg";
          path = "galaxy-waves.jpg";
          hash = "sha256-gLwo8f21SNNPDenrxliYCDP2kltLRf78pQLX5LadHH0=";
        }
        {
          name = "windmill.jpg";
          path = "voyager-12.jpg";
          hash = "sha256-KSvjmX3oKmoAzl5LqlEzIHrQtolf+uZ8ACjsBreiM7E=";
        }
        {
          name = "pink-clouds.jpg";
          path = "pink-clouds.jpg";
          hash = "sha256-RDtuIgJE3gEzdzHh/pXZi1LcNFgSw1WfTH3ALe6/plI=";
        }
        {
          name = "pink-tree.jpg";
          path = "swirly-painting.jpg";
          hash = "sha256-z9kftG/2Ez3r/t1y4hmicwd22gF1OETvWdgLHVdXu1o=";
        }
        {
          name = "whale.jpg";
          path = "whale.jpg";
          hash = "sha256-TvDJxhS4dVulERy5UIN5xYLrvJ30/cSiAJTa2mNnB+g=";
        }
        {
          name = "lit-up-sky.png";
          path = "lit-up-sky.png";
          hash = "sha256-PHk0l+dfyYYOd+0Nb1Oj70giccXNMytIkk3D/Zr/GSY=";
        }
        {
          name = "horizon-2.jpg";
          path = "horizon-2.jpg";
          hash = "sha256-GsEZ4UEosY17RAbNfNs+uVvODwasDty9j2sgvruoVGQ=";
        }
        {
          name = "lighthouse-2.png";
          path = "lighthouse-2.png";
          hash = "sha256-r1NQl/r95HyaYIXovkBdH+mHORTf694PgVJAK5jCKGM=";
        }
        {
          name = "clouds-5.jpg";
          path = "clouds-5.jpg";
          hash = "sha256-iMwtrr7g2pPHggQGKFEQRi59yXL/kaYUO4bppVG0PVo=";
        }
        {
          name = "harbor.jpg";
          path = "harbor.jpg";
          hash = "sha256-ABPsAbiyCmsD2mDgJRkXgoW/qMwsi2NwFju4+p2en1E=";
        }
      ];
}
