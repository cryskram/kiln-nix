# What the lock and login screens know about the wallpapers.
{
  # Where the water starts, as a share of the height, so the clock can stand on it.
  horizons = {
    "mountain-range.jpg".line = 0.69;
    "river-city.jpg".line = 0.69;
    "dark-forest.jpg".line = 0.77;
    "horizon.jpg".line = 0.845;
    "lake-mirror.jpg".line = 0.605;
    "sunset.jpg".line = 0.735;
    "serenity.jpg".line = 0.83;
    "bluehour.jpg".line = 0.655;
    "cottages-river.png".line = 0.7;
    "eclipse.jpg".line = 0.61;
    "city-horizon.jpg".line = 0.87;
    "galaxy-waves.jpg".line = 0.65;
    "beach.jpg" = {
      line = 0.36;
      bright = true;
    };
    "windmill.jpg" = {
      line = 0.72;
      bright = true;
      darkGround = true;
    };
    "grandfather-tree.jpg" = {
      line = 0.83;
      bright = true;
    };
    "sakura-trees-over-river.jpg" = {
      line = 0.65;
      bright = true;
    };
    "temple.jpg" = {
      line = 0.93;
      bright = true;
    };
  };

  # The living sky: which pictures suit which part of the day.
  skies = {
    dawn = [
      "sakura-trees-over-river.jpg"
      "pink-clouds.jpg"
      "temple.jpg"
      "windmill.jpg"
    ];
    day = [
      "beach.jpg"
      "grandfather-tree.jpg"
      "harbor.jpg"
      "nature-valley-1.jpg"
      "windmill.jpg"
      "deer-glade.jpg"
    ];
    dusk = [
      "mountain-range.jpg"
      "sunset.jpg"
      "lake-mirror.jpg"
      "horizon-2.jpg"
      "gentlemen-sunset.png"
      "whale.jpg"
      "city-horizon.jpg"
    ];
    night = [
      "horizon.jpg"
      "cottages-river.png"
      "river-city.jpg"
      "bluehour.jpg"
      "galaxy-waves.jpg"
      "eclipse.jpg"
      "serenity.jpg"
      "lit-up-sky.png"
    ];
  };
}
