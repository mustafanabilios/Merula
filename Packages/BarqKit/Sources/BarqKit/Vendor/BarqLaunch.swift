/// What Barq needs before the app has finished launching. Written by scripts/sync_barq.sh.
enum BarqLaunch {
    static func run() { BackgroundActivity.registerHandlers() }
}
