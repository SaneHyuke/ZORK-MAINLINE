// Plasma loads its standard panel and applies the ZORK wallpaper to each screen.
loadTemplate("org.kde.plasma.desktop.defaultPanel");
const screens = desktopsForActivity(currentActivity());
for (let i = 0; i < screens.length; ++i) {
    const desktop = screens[i];
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/ZorkMainline/contents/images/1920x1080.png");
}
