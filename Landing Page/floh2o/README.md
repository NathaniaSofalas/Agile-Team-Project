# FloH2O frontend

The standalone website is in `dist/`. Upload that directory's contents to a static host. All fonts, illustrations, scripts, and styles are local. No install step, API key, or backend is required.

On this Windows computer, double-click `start.cmd` and open the URL printed in the terminal. It normally uses `http://127.0.0.1:4173` and selects the next available port if that port is occupied. The launcher uses the portable Node.js runtime in `.tools/`. Keep the terminal open while using the site, and press Ctrl+C to stop it.

On computers with Node.js installed, run `npm run dev`. No dependency installation is needed. The generated HTML can also be opened directly from `dist/index.html`.

`npm run build` regenerates `dist/index.html` and `dist/design.css` from the supplied Figma layer data. Edit `dist/styles.css` for responsive styling, `dist/app.js` for interactions, and `preview.html` for the app demonstration. The generator retains Figma layer IDs to make design changes traceable.

The 1440 px desktop composition follows the original frame. Smaller desktops scale proportionally. The mobile layout reflows sections and cards. The obsolete “Member names to be added” note was removed from the populated team section.

Navigation and footer links work. App prototype, demo, and language buttons open a local sample demonstration. Language selection changes the demonstration heading and summary. The landing page remains English. Speech playback depends on voices installed on the visitor's device. The demo uses illustrative values and has no device or server connection.

This is a frontend delivery. Demo requests are not collected or sent. The site has not been published.
