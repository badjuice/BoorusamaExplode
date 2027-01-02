# 0.3.13 (2027-01-02)
- Fixed: The app stopped responding ("isn't responding" popups), even in the background, during large download batches. Every thumbnail rescanned all downloads on each progress update, and each queued or cancelled download started its own notification job
- Changed: Opening the app with thousands of downloads no longer checks every file on the main thread
- Added: The debug log records UI stalls over 2 seconds, and the site behind each HTTP error
- Fixed: Posts without a thumbnail show a "No preview" tile instead of a black gap
- Fixed: realbooru tags past the sidebar's first 60 show the count seen earlier for that tag
- Fixed: Opening a post page shows the full post, so realbooru's uploader and details appear
- Added: File size from the phone or, on tap, from the server when the site doesn't list it
- Added: Download manager filters by site and profile
- Added: Long-press on a download opens or copies the post link and the file link, copies the error, and shares the file only when it is on disk
- Added: Tapping an unfinished download opens its post page
- Added: Settings > Privacy chooses whether links open inside the app or in the browser app
- Added: Back on the home screen asks before closing the app (Settings > Accessibility)
- Changed: A large image cache asks once in a dialog, with Later and Don't show again, instead of a banner on every list. The note also shows in Settings > Data and storage
- Added: Swiping and volume keys change posts while the info sheet is open
- Added: Stats page with downloads, types, months, sites, download folders, data used per connection and tags, all from data on the phone
- Added: Header shows loaded posts out of the site's total
- Added: Optional result number on thumbnails
- Added: Downloaded badge on artist, uploader and related post thumbnails
- Added: Selected posts get an accent border, and selected posts can be unbookmarked together
- Added: Favorite tags on the search screen can be sorted
- Changed: The download quality arrow has its own tap target
- Fixed: Downloaded badges no longer sit under the zoom button
- Fixed: Space below the last item of settings lists, and scrollbars keep a gap from the edge
- Changed: Failing images retry three times instead of five
- Added: The Downloaded page has a search box (post number, site or tag), type and site filters with counts, newest/oldest/largest/smallest sorting, date sections, a fast scrollbar, and a long-press menu to open the post page, copy its link or tags, share, remove from the list or delete the file
- Added: Downloads keep the post's tags from this version on, so the Downloaded page can search them
- Added: Back buttons show how many screens deep you are, and long-pressing back lists the trail by level
- Changed: A GIF hidden for 15 seconds frees its decoded frames

# 0.3.12 (2027-01-02)
- Fixed: Opening a post you already downloaded plays or shows the file on the phone instead of downloading it again
- Changed: Downloaded posts say "Already downloaded" and ask before saving a second copy
- Changed: Link imports skip posts that are already downloaded or already in the download manager
- Added: "Clear failed only" and "Clear canceled only" in the download manager menu
- Added: A queue that holds downloads but starts none for a while is restarted
- Changed: The download manager list shows up sooner after launch, and progress updates no longer re-sort every tab
- Changed: The download manager tabs fit the screen. The open tab shows its name, the others show their icon and count
- Added: The Downloaded viewer shows file details and a link to the original post, and has skip, speed and mute controls and double-tap zoom
- Fixed: The video seek bar shows the loaded part in the chosen colour in every viewer
- Added: GIFs get play/pause and a seek bar
- Added: Coloured badges mark videos, GIFs and still images on thumbnails
- Added: Square grid and minimal list layouts, and a fixed 2, 3 or 4 column choice
- Fixed: Masonry tiles keep the thumbnail's shape when the site doesn't list a size
- Added: A go-to-bottom button appears while scrolling down, in the spot the go-to-top button uses while scrolling up
- Added: A caution tape under the last result says when there are no more pages
- Fixed: realbooru's result count is estimated in posts instead of pages
- Added: The uploader shows as a short badge row under the post toolbar on realbooru and other Gelbooru 0.2 sites, with their post count and a tag menu
- Changed: Comment scores show in a coloured pill with an upvote arrow on Gelbooru 0.2 sites
- Added: Favorite tags show their post count (Settings > Search turns it off), can be grouped by tag type and sorted by post count, name length or age
- Added: Favorite tags belong to the profile they were saved from. Tags saved before this update show in every profile. "Verify tags" removes tags that find no posts
- Added: Saved searches can be sorted by name, use, date or length
- Added: Dracula, Spiderman, Plumber, Tron, Black & Yellow and Radicalism palettes, with labelled preset cards
- Added: "See full changelog" in the What's New popup
- Fixed: Site and profile icons are kept in app storage, so clearing the image cache or Android freeing space no longer makes them download again
- Changed: The profile icon is set under the profile name when creating or editing a profile
- Added: "Test connection" on a profile's Network tab fetches one post with the settings on screen and shows the time or the error
- Changed: Only one toast shows at a time. Repeats show a count, like "Download started (×5)", and an error stays on screen instead of being replaced by a status toast

# 0.3.11 (2026-12-28)
- Added: A pause button in the download manager's top bar pauses every download at once. Running downloads stop and keep what they've saved, and queued ones wait instead of starting. The same button resumes them all, and the pause is kept after the app restarts
- Added: If posts are still waiting for their file link when you pause, the app asks whether to stop those lookups too ("Stop both") or let them continue so their downloads join the paused queue ("Downloads only")
- Fixed: Pause for selected downloads skipped most running downloads, because they report progress rather than a "running" status
- Added: A download that gets no data for 2 minutes is paused and resumed, which opens a new connection and keeps the part already saved. It is tried up to 3 times per download. If the site doesn't allow resuming, the download starts over
- Changed: In the download manager, selection checkboxes appear over the thumbnails, so the rows no longer slide sideways when selecting starts
- Changed: The masonry layout has its own icon instead of one that looked like the grid
- Changed: Blacklisted tags switched off in a post grid stay off in every grid and after the app restarts
- Changed: While the next page of posts loads, placeholder tiles show where it will appear instead of a dot at the bottom
- Added: Downloading selected posts first shows the folder they'll be saved to, with "Save elsewhere" for that download and "Don't ask again". Settings > Download > "Confirm folder for selected posts" turns it back on or off
- Added: AND, OR and NOT typed in capitals in the search bar work as operators. NOT puts a minus on the next tag, AND is dropped since tags are combined anyway, and tags joined by OR become a group in the site's syntax: "( a ~ b )" on rule34.xxx and realbooru, "{a ~ b}" on Gelbooru, "~a ~b" on Danbooru and others

# 0.3.10 (2026-12-27)
- Fixed: Finished downloads stayed at "Enqueued" or "Pending" in the download manager and never showed up in Downloaded. When a stored download was still unfinished, the downloader's own bookkeeping took over the default group's updates, and none reached the download manager for the rest of the session. Updates now reach the manager as well
- Fixed: Finished downloads could be put back to "Enqueued" by the 15-second check. It re-checks each download just before listing it, a late update can no longer undo a finish, and downloads the manager shows as unfinished are updated from the stored result
- Fixed: Bulk downloads and link imports stuck at "getting the file link". A site answering "too many requests" stopped the lookups for the rest of the batch. All lookups for one site now share one queue, wait 15 s, 30 s, 1 min, up to 5 min when the site says it is busy, then try again. A post that still fails goes to Failed with the reason, and Retry looks it up again
- Fixed: Files that were saved as a web page, such as a captcha page, instead of the image. Such a download now fails with "The site sent a web page instead of the file", the page is deleted, and Retry downloads it again
- Changed: The verification screen waits 5 s before it shows, instead of 2 s, so checks that pass on their own stay hidden. Cloudflare's "server overloaded" page no longer counts as a captcha; the request waits and tries again instead
- Changed: Every download runs as a foreground service with a progress notification, not only files over 10 MB, so phones that stop background apps don't cut them
- Added: While posts wait for their file link, a "Getting file links" notification keeps the app running when you leave it
- Added: Before an import or a bulk download of 10 or more posts, the app asks Android for unrestricted battery use, once per session. Settings > Download > Background shows whether it is on
- Added: Files already in the download folder, named "<post number>_<hash>", are added to Downloaded at launch, so a lost download history no longer hides them or downloads them again. Settings > Download > Background > "Find downloaded files" runs it again
- Fixed: A post whose file was deleted counts as not downloaded, so it can be downloaded again
- Added: Selected downloads in the download manager can be resumed, paused, retried, canceled, removed from the list, or deleted from the phone (asks first). Each action applies to the selected downloads it fits, and a selection stays on its downloads while the list reorders
- Changed: While the download manager reads back saved downloads, it shows a spinner with "Loading content..." in the middle of the screen instead of a bar at the top
- Changed: The GitHub button at the bottom of Settings is larger
- Changed: The save-search icon's magnifier has its handle on the left, so the heart no longer covers the glass
- Changed: Muting or unmuting a video is remembered for the next video and after the app restarts
- Changed: Dragging to select posts scrolls faster the farther the finger moves from where the hold began, up to 5000 px/s. The scroll zone at the top and bottom of the grid is measured from the grid instead of the whole screen, and the speed no longer doubles on 120 Hz screens
- Fixed: Starting a selection no longer moves the posts. The selection bar is drawn over the top of the grid instead of pushing it down, and the search bar is hidden in place instead of removed
- Added: Settings > Search > "Keep the results bar on screen". When off, the bar with the post count and layout buttons scrolls away and comes back when you scroll up
- Changed: Seeking a video to a part that isn't loaded asks the site for that exact point instead of the start of its 1 MB piece, so playback resumes sooner. Loaded parts are kept for videos up to half the video cache size instead of only under 100 MB, so jumping back to them plays right away
- Fixed: The green part of the seek bar showed parts of a video that weren't downloaded yet: after a jump the player reported its buffer as reaching the jump point. Green now shows only the parts saved on the phone, which play at once when you jump to them, and it refreshes twice a second instead of every 2 s. Videos played from a fully saved file show all green
- Changed: The skip buttons open with an up arrow and close with a down arrow. All six fit across the screen instead of scrolling sideways

# 0.3.9 (2026-12-27)
- Fixed: Downloads that never started, or vanished from the download manager while their thumbnail still showed them as downloading. The manager only listed a download once the downloader's first update reached the app, so a lost update lost the download. Each download is now saved before it is handed to the downloader, and the 15-second check puts any saved download missing from the manager back in the list
- Fixed: Importing a long links file queued only a few posts. Every post of a site was looked up one by one before any were queued. Sites are now looked up side by side, posts reach Pending in groups of 10 as they're found, and posts already downloaded are skipped without asking the site
- Fixed: Posts whose download was lost were skipped as "already downloaded" when downloaded again
- Added: A Downloaded page with every saved file across all sites, in a grid, masonry or list layout, with a filter by site. It opens from the sidebar and from the download manager's top bar
- Fixed: Videos opened from the download manager play, with play/pause, a seek bar in the chosen colours and the time. The top bar shows which file of how many is open
- Added: The download manager's tabs show a loading bar while the saved downloads are read back
- Changed: Downloads in progress show "-- MB/s" until their first speed arrives

# 0.3.8 (2026-12-27)
- Fixed: The download manager showing an empty list after an update. The downloader read all its stored downloads in one go, so one entry it couldn't read hid every other entry. It now skips unreadable entries and loads the rest, and the debug log says how many downloads it restored
- Changed: Exported download links in the Failed section end with why each one failed, for example "# TaskHttpException HTTP 503". Importing the file still works

# 0.3.7 (2026-12-27)
- Fixed: A likely cause of the download manager freezing after HyperOS closed the app's screen. When the app opened again, its new screen could attach to the downloader before the old one finished detaching, and the old one's detach then left the downloader with nowhere to send updates. The app's screen now registers as the update listener, and a closing screen only removes itself
- Added: Settings > Image viewer > "Seek bar colours": loaded parts of a video get their own colour, with five pairs to pick from (teal and purple, amber and blue, grey and red, lime and magenta, sky blue and orange)
- Fixed: Thumbnails in the download manager load with the profile of the site the download came from, so realbooru thumbnails no longer show as broken while another profile is open. A thumbnail that still fails shows a retry button
- Changed: Words typed with spaces in the search bar become separate tags; text in double quotes stays together
- Changed: New profiles are named after their site, such as realbooru.com, instead of "new profile"
- Changed: Sites without a favicon show their first letter on a colour from their name instead of a globe
- Fixed: Pausing a video while it is still loading keeps it paused once it is ready
- Changed: Download speeds from 1 to 10 MB/s show one decimal
- Fixed: The post count above the posts shortens with "..." on narrow screens instead of pushing the buttons off the edge

# 0.3.6 (2026-12-27)
- Fixed: Downloads stuck as Enqueued in the download manager after their file was saved. The downloader's status updates stop reaching the app in some sessions (still being traced), so every 15 seconds the app now checks the downloads the manager is waiting on: a download the downloader no longer holds is marked complete if its file is on the phone, and failed if not. It has to be missing on two checks in a row first
- Added: Download counters in the debug logs: how many status updates the downloader sent and how many reached the app, to find where they stop
- Added: Tapping download on a post that is already downloading asks whether to cancel it, instead of doing nothing
- Changed: The download row in a post's long-press menu shows "Downloading (37%)", updating live, "Waiting to download" while queued, and "Download again" once saved. Tapping it while downloading offers to cancel
- Changed: Long-press menus show "Remove from favorites" for a favorited post or tag
- Added: Icons on every long-press menu: posts on all sites, tags, bookmarks, bulk downloads and profiles
- Changed: Tapping a past or saved search runs it right away. Settings > Search > "Tapping a past search runs it" turns this off to add the tags to the search bar instead
- Changed: Saved searches keep their own order: searching one again no longer moves it to the top. A new saved search goes on top, and the reorder button on the Saved header opens a list you can drag into any order
- Changed: The save-search button sits between the search's menu button and the first tag, and shows a magnifier with a small heart, filled red when saved
- Added: Video seek bar shows the loaded parts in light grey behind a thinner played line, including parts already in the video cache from earlier views or jumps
- Added: Skip buttons above the seek bar: tap the fast-forward icon to show -30 s, -10 s, -5 s, +5 s, +10 s and +30 s
- Added: Settings > Image viewer > "Wait before resuming a stalled video" (off, 3, 5, 10, 20 or 30 s, default 5 s). A video that runs out of data stays paused until that much more has loaded, so slow sites like realbooru play in longer stretches instead of stopping every second
- Changed: Comments on realbooru, rule34 and other Gelbooru-style sites show an avatar with the commenter's initial, the name and how long ago, with the exact date on long press
- Changed: Posts per page goes in steps of 10 to 60, then 80, 100, 120, 150 and 200, instead of one at a time
- Changed: The download manager menu has dividers between the export, import and clear actions
- Added: Icons on the download manager tabs
- Added: A select-all button between the layout button and the menu above the posts: it turns on selection with every loaded post selected
- Fixed: Pausing a video while it waits for more data keeps it paused
- Fixed: [Realbooru] File details showed JPG for posts that play as GIF or video; they now show the type of the loaded post
- Fixed: Page dots under swipeable pages threw an error when their page view was attached twice during a rebuild

# 0.3.5 (2026-12-26)
- Fixed: The download manager stopped updating while the notifications kept moving. Download events go through a one-at-a-time queue inside the downloader, and one event that never finished blocked every later one for the rest of the session: the manager, the logs and the saved download state all froze after the first event. A stuck event is now dropped after 20 seconds and logged, and events no longer wait on a helper isolate
- Fixed: Large videos no longer get cut every 10 minutes. Realbooru sends about 100 kB/s per connection, so a 70 MB video takes 15 to 20 minutes, longer than Android lets a background job run; files over 10 MB now download as a foreground service
- Changed: One notification for all downloads, with how many are done and failed, instead of one per file
- Fixed: "Retry all" moves failed downloads to Pending right away, and stores that, so a crash before they start keeps them pending
- Fixed: Saving the debug logs failed with a PathAccessException: Android only accepts images and videos in Pictures. Logs now go to Download/BoorusamaExplode
- Added: The downloader's own warnings and errors appear in the debug logs under Download
- Added: Export and import post links in the download manager (menu, top right). Export saves a .txt to Download/BoorusamaExplode with one post link per line, from the current tab or from all tabs; import takes pasted links or a .txt, separated by commas, spaces or new lines, looks each post up under the profile for its site and queues it
- Fixed: Posts of a bulk download still waiting for their file link were lost when Android closed the app, because only the app held them. They are now saved and queued again when the app next starts
- Added: Download settings for request pacing: downloads per site, how many post pages a bulk download looks up at once (1 to 3, default 2), and a pause after each lookup (off to 5 s, default 0.5 s), to stay under a site's rate limits
- Changed: The tab counts in the download manager show the full number instead of stopping at 999+
- Improved: Videos are saved to the video cache in 1 MB pieces as they play, so jumping back plays from the phone instead of downloading again. Only the parts you watch are fetched, one request per jump, and once every piece is in, the video plays from the cache next time. Pieces count toward the video cache limit
- Added: A heart on the search results row saves the current tag search; it shows under Saved searches on the search page. Saved searches in the history list use the same heart instead of a star
- Added: The favorite star shows on tags in the search bar and in the suggestions while typing
- Fixed: [Realbooru] Posts with more than about 60 tags list all of them. The site's search sidebar, where the app reads tag types and counts, stops after about 60; the rest now come from the result itself, without a count
- Fixed: [Realbooru] Tags with an apostrophe, such as saying_don't_stop, show the apostrophe instead of "&#039;"
- Fixed: The What's New popup keeps its title and the holiday banner at the top while the list scrolls, with a visible scrollbar
- Fixed: The layout picker shows all layouts in one list, with icons and names no longer overlapping

# 0.3.4 (2026-12-26)
- Added: Importing profiles asks whether to add them next to your current ones or replace them all; when adding, a site you already have is skipped. Before, an import always deleted every existing profile
- Changed: Every feature is unlocked. The build no longer runs upstream's free tier, which allowed one bulk download at a time and one saved task, blocked pausing and resuming bulk downloads, and locked the custom home screen and theme colors behind a subscription this app can't sell
- Changed: Up to 5 simultaneous downloads (was 10), 3 by default (was 5). A saved value above 5 becomes 5
- Improved: Bulk downloads look up file links for two posts at a time instead of one, so realbooru batches queue faster while the site never gets more than two page requests at once
- Removed: The "rate this app" popup, which would have opened a Play Store page that doesn't exist for this app
- Fixed: [Realbooru] A post page that comes back empty or not as text shows as not loaded instead of throwing an error

# 0.3.3 (2026-12-26)
- Fixed: Retry on a failed download's notification re-queues the download in the background, with its automatic retries restored, and closes the notification. Before, it opened the app on the download manager and the retry only happened if the app caught the request
- Fixed: A likely cause of downloads stuck in Pending: the download manager could stop receiving download events while the notifications kept moving and new downloads never appeared. The downloader's event stream accepted one listener for the app's lifetime; it now accepts a new one when the download runtime is rebuilt, and is no longer reset when the old one closes
- Added: Download lifecycle in the logs: queued, started (with time spent in the queue), first progress, 25/50/75% with size and speed, paused, retries with the reason, and completion with size and duration
- Added: Uncaught errors and crashes are written to the logs with the first lines of the stack trace, under "Error"
- Added: Screens and popups opened and closed, under "Navigation", and when the app goes to the background or comes back
- Added: The session start line names the app build, phone model and Android version
- Improved: Network lines show the response size, mark 304 "not modified" answers, log HTTP errors as warnings, and give a plain reason when a request gets no answer (DNS lookup failed, connection reset, timed out, TLS handshake failed) instead of "unknown"

# 0.3.2 (2026-12-26)
- Fixed: Bulk downloads show every selected post in the download manager right away, as "Queued, getting the file link", instead of one at a time while each realbooru post page is fetched
- Fixed: An old failed download no longer shows its error in a popup every time the app starts, and errors read as one line (for example "The site is busy (HTTP 503)") instead of the server's raw HTML page
- Changed: Downloads retry 3 times on their own instead of once, which gets past most "site is busy" errors
- Added: Tap a finished download to open it full screen in the app, swipe between files, and share them
- Added: Download dates in the download manager, a button to list oldest or newest first, and a visible scrollbar you can drag
- Changed: The settings button in the download manager opens the download settings directly, so back returns to the manager
- Removed: The "Downloaded" gallery, which showed up empty
- Added: Logs are kept between sessions, up to a size you choose in the debug logs menu (off, 1, 5, 10 or 25 MB; 5 by default)
- Added: Download results (completed, failed with the HTTP code and reason, canceled) are written to the logs
- Added: Log counts on the category filters of the debug logs, and a "Clear logs" option that asks first
- Fixed: Saving the debug logs to a file now confirms where it went, with a Share button, or says why it failed
- Added: Saved searches: a star on any history entry pins it at the top of the search page
- Added: A remove button on each history entry, and 15 recent searches instead of 5
- Changed: Tags opened by tapping them (on a post, for example) go to their own "Opened tags" list instead of mixing with typed searches
- Changed: [Realbooru] Tag counts show with "~" because realbooru's own counter drifts (tagme shows about twice the real number); hold a tag and pick "Count posts exactly" to get the real count from the search pages, kept for a day
- Improved: Icons next to the text in menus

# 0.3.1 (2026-12-25)
- Fixed: Downloads stop with "Not enough storage" when less than 100 MB would be left on the phone, instead of freezing at a fixed percentage
- Fixed: Downloads cut off by a full disk or a closed app show up as failed, with a Retry button, the next time the app starts; their frozen notifications are removed
- Fixed: The download manager keeps showing the progress bar of running downloads; late status updates no longer replace it, and it survives a restart
- Added: Retry button on the notification of a failed download
- Added: Download notifications show the downloaded and total size, the percentage and the speed
- Added: Setting for how many files download at the same time (1 to 10, default 5), under Settings > Download
- Fixed: [Rule34] Works without an account again. The site's API now refuses requests without an API key, so posts are read from its web pages; when Cloudflare asks for a CAPTCHA, the app shows it once in a built-in browser
- Added: A star on tags that are in your favorite tags
- Added: Adding a site the app doesn't know detects its engine (Danbooru, Gelbooru 0.1/0.2, Moebooru, e621, Philomena, Shimmie2, Szurubooru, Hybooru) and preselects it; a Detect button runs it again
- Changed: The Information popup credits badjuice, with links to the GitHub profile, the repository, issues and the original Boorusama
- Changed: The changelog keeps BoorusamaExplode releases apart from the original app's, with release dates and colored entry types

# 0.3.0 (2026-12-25)
- Fixed: [Realbooru] Tags are colored and grouped again, show post counts, and open a search when tapped
- Fixed: Videos play while they load; the video cache no longer downloads the same file in parallel
- Fixed: The download manager shows queued, running and finished downloads correctly
- Fixed: Search history is saved reliably
- Fixed: Leaving tag selection returns straight to the post
- Added: Retry all failed, clear completed and clear failed actions in the download manager
- Added: The download button shows a progress ring and a filled check when done; thumbnails show progress too
- Added: Toasts when a download is queued and when it finishes
- Added: The comment button shows how many comments a post has
- Added: The video trackbar shows how much has loaded, and a thin progress line stays visible when the details sheet is open
- Added: The video player's options menu can switch the video engine
- Added: A layout button in the results header switches between three card layouts (standard, masonry, classic) and two list layouts (compact, detailed)
- Added: The tags menu has "Copy all tags", and long-pressing a tag opens copy, search, favorite and blacklist even when tag details fail to load
- Changed: Downloads go to Pictures/BoorusamaExplode by default, and the first download asks where to save
- Changed: Folders outside Download, Pictures or Documents ask for All files access
- Changed: Settings link to this fork's repository, issues and email
- Improved: The viewer shows a loading ring with percent and size in the middle of the image
- Improved: Errors show a short message such as "No connection" with a reload button; details can be turned on from the debug logs menu
- Improved: While a video buffers, the current frame stays on screen instead of the preview image
- Improved: Debug logs show each entry's level with an icon, label and color, and can be filtered by level

# 0.1.0 (2026-10-25)
- Added: First release of the BoorusamaExplode fork, based on Boorusama 4.6.1. It shipped two rounds of work at once, the realbooru and download fixes (0.1) and the features below (0.2), so the next release is 0.3.0
- Fixed: [Realbooru] Comments, tag counts, swiping between posts, video and GIF badges
- Fixed: Bulk downloads resolve the real file URL, skip duplicates and keep a history
- Added: Optional download folders per site, search and media type, and a gallery of downloads
- Added: Loading progress and retry on images, offline indicator, long-press back for history
- Improved: Videos keep playing muted during calls

## Boorusama (original app)

Releases of the app this fork is based on, by Nguyen Duc Khoa.

# 4.6.1 (2026-10-12)
- Added: PIN app lock and app-preview blur for privacy
- Added: An option to download only over Wi-Fi
- Added: Optional metadata files alongside downloads
- Added: Support up to two quick actions on post thumbnails
- Added: Per-profile media host overrides
- Improved: Favorite tag and label management
- Added: [Anime-Pictures/Zerochan] Bulk download support
- Added: Arabic and Indonesian, update Turkish, Tamil, and Spanish translations

# 4.6.0 (2026-10-11)
- Added: PIN app lock and app-preview blur for privacy
- Added: An option to download only over Wi-Fi
- Added: Optional metadata files alongside downloads
- Added: Support up to two quick actions on post thumbnails
- Added: Per-profile media host overrides
- Improved: Favorite tag and label management
- Added: [Anime-Pictures/Zerochan] Bulk download support
- Added: Arabic and Indonesian, update Turkish, Tamil, and Spanish translations

# 4.5.0 (2026-06-14)
- Added: Support for Nozomi
- Added: [Sankaku] Favorite support
- Added: [Suzurubooru] Pool and comments support
- Added: [Danbooru] Support displaying comment emojis and wiki content
- Added: Last-page jumping for sites that support it
- Improved: Dtext rendering
- Improved: Post details copy action with more media and link options
- Improved: Cloudflare/DDOS challenge handling
- Improved: Data transfer reliability

# 4.4.0 (2026-03-15)
- Changed: Custom profile icon
- Changed: Instant feedback when favoriting or voting
- Added: [Eshuushuu] Support login, user profile, comments
- Added: [Danbooru] Confirmation dialog before modifying favorite groups
- Changed: Captcha dialog now auto-dismisses after challenge is solved
- Changed: Various bug fixes for some sites

# 4.3.0 (2025-12-13)
- Added: [Gelbooru 0.2, Shimmie2] Login and favorite support
- Added: Random sort option for bookmark
- Added: A button to lock screen when viewing video, also keep screen awake during video playback
- Changed: Double tap on the left/right side of the screen to seek backward/forward in video player
- Changed: Cache video by default for smoother playback, can be turned off in global/profile settings
- Added: WebView and MPV as alternative video player engines
- Added: A button to browse uploads from a specific uploader in post details
- Added: Support for Eshuushuu  
- Added: Support override image viewer settings with profile-specific settings
- Changed: Long press on the download button will show more download options

# 4.2.0 (2025-09-12)
- Changed: TikTok swiping support in image viewer
- Improved: Backup system with batch export/import and automatic backup support
- Improved: Haptic feedback throughout the app
- Changed: Grouped tags by category for a few sites that previously didn't support it
- Changed: Copy image to clipboard functionality
- Added: New grid size options: "tiny" and "micro" for more compact viewing
- Changed: Enhanced multi-select functionality across multiple screens
- Removed: All analytics/tracking
- Added: Hybooru support
- Changed: Bring back support for a certain site that previously had data parsing issues
- Added: Basic syntax highlighting for raw tag queries
- Changed: Various UI/UX improvements, translation update and bug fixes

# 4.1.0 (2025-06-13)
- Added: Profile-specific blacklist
- Added: Support adding custom blacklist tags for each individual bulk download task and template
- Added: Support adding raw query directly to favorited tags
- Added: A new option to put the search bar at the bottom of the screen
- Added: Support for Idol Sankaku
- Added: Android's monochrome icon variant
- Added: A new grid's popup menu for easier access to various actions
- Changed: Bookmark listing screen is now using the same layout as other screens
- Changed: Bookmark's images are now using a separate storage so clear cache won't affect them
- Added: Italian translation

# 4.0.0 (2025-02-21)
- Added: Introduce Boorusama Plus that unlocks additional features like theme, home screen, layout customization, and more.
- Changed: Major image viewer and video player overhaul.
- Changed: Make the app more responsive on larger screen devices.
- Improved: Bulk download with more features like download list, download history, templates, and more
- Changed: Proxy support (HTTP, SOCKS5).
- Added: A new image list layout: Classic.
- Added: A new backup method to quickly transfer data between devices in the same network.
- Added: A new option to automatically fetch notes when viewing a post.
- Added: A new option to keep search bar visible when scrolling.
- Added: Support navigating between posts using volume keys.
- Changed: Various bug fixes and UI/UX improvements.

# 3.22.6 (2025-01-25)
- Changed: Minor scrolling/swiping tweaks.
- Fixed: Data loading issue on certain sites
- Added: A new experimental video player engine that has better performance for certain devices and video formats. Can be enabled in settings.
- Changed: Attempt to bypass firewall protection for some sites.
- Changed: Update translations for Turkish, French, Chinese, Ukrainian.
- Added: New languages: Tamil and Korean.

# 3.21.0 (2024-10-19)
- Added: [Danbooru] An option to hide banned posts
- Added: Support for Hydrus Network and anime-pictures
- Added: A new booru profile option to include extra tags in every search
- Changed: Redesign bulk downloader, remove legacy download method
- Added: Support swiping between images when in landscape mode
- Changed: Hide system UI when UI overlay is hidden in image viewer
- Fixed: An issue where changing orientation will cause the home page to reset
- Fixed: A few issues when viewing notes
- Changed: More UI/UX improvements to desktop version
- Changed: Minor bug fixes, UI adjustments and translation updates

# 3.20.0 (2024-08-02)
- Added: [Szurubooru] Support post voting and tag colors
- Added: [Danbooru] A saved search context menu
- Changed: Adding multiple tags in one search and raw tag query is now supported
- Changed: Ignore blacklisted posts when bulk downloading
- Changed: Experimental support for custom image listing settings for each profile
- Fixed: Import issue on older Android devices
- Added: A rotate button when viewing original size image on desktop version of the app
- Changed: Update translations for Chinese, German, Urkrainian, Turkish, and Romanian
- Changed: Bug fixes and UI adjustments

# 3.19.1 (2024-07-16)
- Fixed: Download issue on Android 10
- Fixed: Incorrect post count on some sites

# 3.19.0 (2024-06-22)
- Added: [Gelbooru 0.2.5] Support for favorites, you will need to provide additional information in the profile for it to work
- Changed: Experimental download support to specific SD card folders
- Added: New option to change slideshow mode
- Added: An option to mute video by default
- Changed: Tag blacklisting is now case-insensitive
- Changed: Various bug fixes and UI/UX enhancements

# 3.18.1 (2024-06-10)
- Fixed: An issue where downloaded images won't show up
- Added: Show file path when a download is completed

# 3.18.0 (2024-06-09)
- Added: A Download manager where you can view and manage all your downloads for each session
- Added: Enable download configuration for Szurubooru, Zerochan, shimmie2 and Philomena
- Changed: Each profile now can have its own download location
- Added: A new `search` token for download filename formatter to include current search
- Changed: Android's Edge to Edge Mode is now enabled by default
- Improved: Image loading speed for some sites
- Changed: Minor bug fixes and UI adjustments

# 3.17.0 (2024-06-01)
- Added: Reduce Animations option in settings
- Added: Image Viewer settings
- Changed: Minor bug fixes, UI adjustments and translation updates

# 3.16.0 (2024-05-17)
- Added: Slideshow
- Added: Allow users to remove all booru profiles
- Added: A context menu for various places that display tags
- Changed: Various bug fixes and UI adjustments

# 3.15.2 (2024-05-10)
- Added: A way to bypass Cloudflare's anti-bot protection so some sites can be accessed again
- Changed: Attempt to fix blacklisted tags not working properly on some occasions
- Fixed: An issue where download notifications got stuck with random progress

# 3.15.1 (2024-05-04)
- Fixed: A bug on landscape tablets that prevents users from searching.
- Fixed: A bug that causes autocomplete to not show up on some devices.
- Fixed: An issue where download notifications won't show up as completed on some devices.

# 3.15.0 (2024-04-28)
- Changed: Track download progress in notification
- Added: An option to blur explicit content when viewing posts
- Added: Allow playback speed adjustment for videos
- Fixed: An issue where viewing video in landscape mode won't show the video controls
- Changed: Minor bug fixes and UI adjustments

# 3.14.1 (2024-04-20)
- Fixed: An issue where bulk download won't start on some sites
- Changed: Minor bug fixes, UI adjustments and translation updates

# 3.14.0 (2024-04-12)
- Added: Allow users to delete the current selected profile
- Added: A new accessibility page in settings
- Added: Some new options for boorru profiles
- Added: A sort button for blacklisted tags page
- Added: Support zooming in on videos using double-tap and pinch-to-zoom gestures
- Added: A System theme
- Fixed: An issue with biometric lock not working properly on some devices
- Changed: Bug fixes, UI adjustments and translation updates

# 3.13.1 (2024-04-08)
- Fixed: Some color issues with light theme
- Changed: Attempt to fix an issue where the app fails to start up on some devices (again...)

# 3.13.0 (2024-04-02)
- Added: [Gelbooru] Support loading notes and child posts
- Changed: [Zerochan] Initial support for tag coloring
- Fixed: [Danbooru] Grey screen issue when an API key is missing needed privileges
- Fixed: An issue where tapping on a tag won't search automatically
- Fixed: Sharing image option disappearing on the first time it's used
- Changed: Attempt to fix an issue where the app fails to start up on some devices (again)

# 3.12.5 (2024-03-28)
- Fixed: Data loading issue on some sites
- Changed: Attempt to fix an issue where the app fails to start up on some devices

# 3.12.4 (2024-03-23)
- Added: Translations for Thai and Norwegian Bokmål
- Added: A way for users to report issues and contact the developer
- Fixed: An issue with importing/exporting bookmarks

# 3.12.3 (2024-03-16)
- Added: An error screen with information when the app fail to start up
- Fixed: An issue in shimmie2 where images are downloaded without an file extension
- Fixed: A bug that prevents grid's header from showing up in some sites
- Changed: Sharing image will now include the image's extension properly
- Changed: In paginated mode,refreshing the page will refresh the current page instead of going back to the first page

# 3.12.2 (2024-03-11)
- Added: A new profile option to show artist name in the image grid
- Changed: Included an option to adjust the image's aspect ratio for standard grid
- Changed: Expanded the range of values for posts per page selection.
- Changed: Bug fixes.

# 3.12.1 (2024-03-09)
- Removed: Redundant phone permission
- Changed: Notification permission is now not required to download images
- Added: Allow user to remove custom download location.
- Fixed: An issue where notifications stop showing after a while. Clear the app's data or reinstall the app are required.
- Fixed: Performance issues when the user has a lot of blacklisted tags
- Changed: Minor bug fixes and UI adjustments

# 3.12.0 (2024-03-01)
- Added: Support Szurubooru
- Added: Allow gestures and preview image's thumbnail button to be customized for each profile
- Added: Options to adjust the image grid padding and image viewer's UI overlay
- Improved: The search page to make it more convenient to use
- Changed: Bug fixes and performance improvements

# 3.11.0 (2024-02-18)
- Added: Show original source for bookmarked posts and allow tapping on a tag to search for it
- Added: A custom option for advance rating filtering
- Added: A 'source' metatag for blacklisting posts with a specific source e.g. `source:*example.com* score:<0`
- Added: [Moebooru] Allow logged-in users to favorite posts and view their favorites
- Improved: The performance on certain sites
- Changed: Bug fixes and UI adjustments

# 3.10.1
- Added: A toggle for changing page indicator postition
- Changed: Performance improvements and bug fixes

# 3.10.0 (2024-01-31)
- Added: Introduce swipe gesture for paginated mode.
- Improved: Enhance user experience for favorite tags with improved UI and additional options.
- Changed: Integrate Weblate for translation.
- Changed: Address issue where sound won't play on WebM files.
- Changed: Overall UI/UX improvements.

# 3.9.2
- Fixed: An issue where webm files cannot be played.
- Fixed: Tag highlighting not working on some sites.

# 3.9.1
- Added: An option to hide bookmarked posts from search results.
- Changed: Bug fixes and UI/UX improvements.

# 3.9.0 (2023-12-22)
- Added: Support exporting/importing booru profiles and settings.
- Changed: Centralize all export/import options into a new section in settings.
- Changed: Display more information in file details.
- Added: An 'uploaderid' metatag to filter posts by uploader ID.
- Added: Enable swipe-from-edge gesture to navigate back on most pages.
- Changed: Address several issues with the video player.

# 3.8.1
- Fixed: An issue where the download won't start in bookmark details.
- Added: A button to display some statistics for the current query.
- Fixed: The crash issue on some devices using Android 8 and below.

# 3.8.0 (2023-12-02)
- Changed: Migrate to Material 3, support dynamic theme color for Android 12+
- Added: Show more information in bookmark details
- Added: More privacy focus features like incognito keyboard, biometric lock
- Added: An option to duplicate a profile
- Added: An option to clear image cache on startup
- Added: [Danbooru] A button to show a post version history
- Added: [Gelbooru] A favorite tab
- Changed: A lot of bug fixes and UI adjustments

# 3.7.1 (2023-11-14)
- Added: A mute button for videos
- Added: An option in profile settings to change default image resolution
- Changed: Minor bug fixes

# 3.7.0 (2023-11-05)
- Added: Introduce custom filename formatting for downloaded files, which you can find in profile settings.
- Improved: Bookmark management, you can now filter and sort bookmarks.
- Added: Allow the import/export of bookmarks as a file.
- Changed: Make search suggestions more responsive.
- Added: [Danbooru] Artist search page.
- Changed: Performance improvements and bug fixes.

# 3.6.0 (2023-10-26)
- Added: Tag highlighing for various sites
- Added: [Danbooru] Support tag editting
- Fixed: An issue where downloading a video would result in an image file for some sites.
- Changed: Performance improvement and bug fixes

# 3.5.3 (2023-10-10)
- Added: Data and Storage settings
- Added: [Gelbooru V2] Tag highlighting in post details
- Fixed: Resolve an issue with certain sites not functioning on Android 7 and below
- Changed: Address several minor bug fixes

# 3.5.2 (2023-10-07)
- Fixed: Reordering profiles not working again
- Fixed: Filter won't be applied properly
- Added: A default new when creating a new profile
- Changed: Update Spanish translation

# 3.5.1 (2023-10-05)
- Changed: Minor bug fixes

# 3.5.0 (2023-10-04)
- Added: Support for Gelbooru V1, Sankaku, Philomena, Shimmie2
- Added: Support export bookmarks as file (Will add import feature in the future)
- Added: [Zerochan] Allow bulk download
- Added: [Danbooru] Basic Dmail support
- Added: A button to move to search page from favorites page
- Fixed: Bulk download not working on some devices
- Fixed: Image failing to load on some sites
- Fixed: Reordering profiles not working properly
- Changed: Various bug fixes and UI adjustments

# 3.4.1 (2023-09-24)
- Fixed: An issue where some buttons are not tappable
- Fixed: A bug that causes images to not load properly when switching between tabs

# 3.4.0 (2023-09-19)
- Added: [Danbooru] Profile page
- Added: [Moebooru] Show parent/child posts in post details
- Added: An option to import/export blacklisted tags as text
- Added: Support for all Gelbooru v0.2 sites (hopefully)
- Added: Support for Zerochan
- Changed: Only auto-blacklists censored tags on Danbooru, not other Danbooru-based sites
- Fixed: An issue where video don't display duration on some sites

# 3.3.5 (2023-09-01)
- Fixed: An issue from the previous update that causes some sites to not load properly
- Changed: Minor bug fixes

# 3.3.4
- Fixed: An error that causes a certain site to not load properly
- Added: [Danbooru] Censored tags to the default blacklist if the user doesn't have the privilege to view them.
- Changed: Minor bug fixes.

# 3.3.3 (2023-08-27)
- Changed: Autoplay MP4 videos.
- Added: A button to retry a failed/canceled download in bulk download page
- Added: Introduce a `downvotes` metatag to the global blacklist for filtering posts with more than a specified number of downvotes (e.g. `downvotes:>5`).
- Improved: Enhance loading speed in specific scenarios.
- Added: [Danbooru] Enable users to share any links and redirect them to the upload page.
- Fixed: Resolve an issue causing the app to crash when consecutively opening multiple videos.

# 3.3.2
- Changed: Include some text to make configuring sites less confusing
- Changed: Reintroduce video handle for skipping forward and backward.
- Added: Show download toast when a download starts

# 3.3.1
- Fixed: An issue where a certain site does not parse data correctly.
- Added: [Danbooru] Show artists' URLs on the artist page.
- Changed: Minor UI adjustments.

# 3.3.0
- Changed: Groundwork for desktop version
- Changed: Move all items in the bottom navigation bar to the side drawer
- Changed: Update overall UI, UX for creating/editing/selecting sites
- Changed: Blacklisted tags are now can be turned on/off in image list
- Changed: Global blacklisted tags are now using Danbooru's blacklist syntax. Also support filter using rating and score
- Added: [Danbooru] Related tags and tag cloud 
- Changed: Minor bug fixes and UI adjustments

# 3.2.1
- Fixed: An issue that causes users to be unable to select a download folder if the app is installed in a different user space
- Changed: Minor updates to Chinese (Simplified) translation

# 3.2.0 (2023-07-03)
- Changed: Initial forum support for Danbooru
- Added: Comment support for Gelbooru
- Changed: Revamp the details page for Moebooru to match the other sites
- Added: A recently popular tab for Moebooru
- Changed: Streamline the booru site selection process
- Changed: Revamp the UI for tag list
- Fixed: An issue where changing the booru site won't register until the app is restarted
- Fixed: An bug where blacklisted tags are not properly applied
- Added: Chinese (Traditional) translation and update Spanish translation
- Changed: Minor UI adjustments and bug fixes

# 3.1.0 (2023-06-21)
- Added: Support for e621/e926
- Added: Some translations for Turkish and Ukrainian
- Added: And update translations for French and Chinese (Simplified)

# 3.0.3 (2023-06-18)
- Changed: Adjust the sensitivity of the swipe to dismiss gesture
- Fixed: An issue where you can't tap on the translation notes
- Added: A highest quality option for choosing image quality
- Changed: Update translations for German and Portuguese (BR)
- Fixed: A few UI glitches

# 3.0.2 (2023-06-14)
- Fixed: A bug where '-' and '~' search operators don't work
- Added: A quick action context menu for adding tags to global blacklist in post details
- Added: A page input field when using pagination
- Added: Translation for Portuguese (BR)
- Changed: A few minor UI adjustments and bug fixes

# 3.0.1 (2023-06-11)
- Fixed: Display issues on tablets
- Changed: Various bug fixes

# 3.0.0 (2023-06-10)
- Added: Support other boorus sites
- Changed: Redesign details page
- Improved: Performance when loading images
- Changed: Bulk download is now out of beta, no need to stay in the screen to keep the download going
- Added: A translation project for the app

# 2.11.2
- Fixed: Broken thumbnails

# 2.11.1
- Fixed: Issue with bulk download permissions not being granted correctly
- Changed: Resolved issue with bulk downloads not showing any progress
- Changed: Temporarily disabled related tags in the search page 
- Fixed: Some network security issue

# 2.11.0 (2023-03-05)
- Added: A user details page
- Added: A new settings for performance
- Changed: You can long press a tag to quickly add it to blacklist in post details
- Added: A view comments button in context menu
- Added: Compatibility support for Android 13
- Changed: Use higher quality images for animated posts' thumbnails

# 2.10.0 (2023-02-17)
- Added: Support for favorite groups
- Added: A search bar in search history page
- Improved: Reduce memory usage when loading images
- Fixed: A bug where pick a previous item with multiple tags in history will be meshed into 1 tag
- Fixed: The API access denied issue

# 2.9.0 (2023-01-22)
- Changed: Replace preview menu with context menu when long press an image  
- Added: A mode where you can select multiple images at once to perform actions on them. You can find it in the context menu  
- Changed: Open search page will now auto focus the search bar. You can turn it off in search settings  
- Added: A rotate button in full image view  
- Changed: Partially support Japanese language  
- Added: Show more useful error messages
- Fixed: An issue where download failed to start when using experimental download method  
- Fixed: A bug that caused pages to be skipped when browsing character/artist posts  

# 2.8.4 (2023-01-13)
- Removed: Curated section
- Changed: Posts with Flash format are hidden because the app can't play Flash files at all
- Changed: Minor compatibility fixes with animated posts

# 2.8.3 (2022-12-31)
- Changed: Images in pools are now sorted in decreasing order, which means newer images are showed first
- Changed: Slightly increase pool loading speed
- Changed: Tapping on favorites count now will show a list of users that favorites a post correctly
- Fixed: An issue where pool cover images cannot be showed
- Fixed: A bug where the app failed to search for any tag combination that has fewer than 60 items 

# 2.8.2 (2022-12-29)
- Fixed: An issue where images failed to load

# 2.8.1 (2022-12-27)
- Fixed: An issue where search history cannot be cleared
- Fixed: Various internal errors

# 2.8.0 (2022-11-27)
- Improved: Overall performance when loading images
- Changed: Persist date selector at bottom in explore page
- Added: Support pagination for search page
- Changed: Make search bar in search page scrollable
- Changed: Prevent adding duplicate tag in search page
- Added: Show total results when searching for images
- Added: A new screen to manage history tags
- Changed: Minor UI adjustment
- Fixed: An issue where user can't move cursor in search bar
- Fixed: An issue where only 20 translation notes can be loaded

# 2.7.0 (2022-11-15)
- Added: Saved search. 
- Changed: Revamp post details, show more information by default.
- Added: A button to switch to a gallery mode that focus only on image.
- Added: A quick favorite button in image list.
- Added: A button to view post in browser
- Added: Favorite tags. Now you can save your frequently used tag at ease. Support import/export tag string as text.

# 2.6.1
- Fixed: A bug where a download will fail if copyright tags are not present.

# 2.6.0 (2022-10-30)
- Added: Introduce bulk download images (BETA).
- Changed: The app now use masonry layout to display images.
- Added: Allow deleting individual history tags
- Added: A button to open up quick action menu for selected tags in search page.
- Changed: Buttons in character/artist page will stay in place when the body is scrolling up
- Changed: Increase animation speed when swiping between posts
- Added: A "Changelog" section in Settings.
- Removed: Grid preview in Settings because it's a pain to maintain :(
- Fixed: An issue where zooming the image will also zoom all the buttons
- Fixed: A bug where favoriting a post that has a parent will cause blank screen

# 2.5.2
- Fixed: A weird issue where opening up a keyboard on the search page will make things slower to load.
- Fixed: An issue on the detail page where swiping left and right will cause the pools text to disappear and reappear 
- Fixed: A bug that causes the search timeout to be very slow to appear
- Fixed: A bug on the detail page that will make the screen appear blank when tapping on one of the preview images.
- Changed: Make the favorite button and vote buttons more responsive to input.

# 2.5.1
- Fixed: A huge bug that prevents logged-out users to see anything
- Fixed: An issue where the quick filters on top of the home page and search page don't work
- Fixed: An issue with typing quickly and press submit in the search bar won't display the result properly
- Fixed: The circular scrolling bug in Explore/Most Viewed page
- Changed: Minor UI adjustment.
- Added: Belarusian translation.

# 2.5.0 (2022-10-10)
- Added: Post voting for logged in user
- Added: A "Hot" section on Explore page
- Added: An option to switch to an alternative download method
- Changed: Make metatags easier to access on the search page, also list today's most trending tags.
- Added: Show more stuff on the detail page.
- Changed: Tap on vote count and favorite count to see who favorites/votes for that post. 
- Added: Russian translation.

# 2.4.0 (2022-09-23)
- Changed: Highlight search terms in suggestions
- Added: A favorite button in the image context menu
- Fixed: An issue where suggested tags on the search page aren't displaying properly
- Changed: Minor UI adjustments

# 2.3.0 (2022-08-04)
- Added: Support landscape mode, recommend for tablet users
- Improved: Tag search speed
- Added: Show past searches in the suggestion
- Changed: Minor UI, UX adjustment
- Changed: Bug fixes and optimization

# 2.2.0 (2022-07-23)
- Added: A quick action to add a tag to the blacklist
- Added: An option to edit a blacklisted tag entry
- Changed: Whitespace is automatically converted to underscore in the search bar so you don't have to manually type it.
- Added: A home button to make it easier to get back to the home screen
- Added: An option in settings to use original quality as default when viewing the image in full view
- Fixed: An issue where the parent-child UI won't display properly
