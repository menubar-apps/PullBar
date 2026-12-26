# PullBar

<p align="center">
  <a href="https://github.com/menubar-apps/PullBar"><img src="https://img.shields.io/badge/-PullBar-black?logo=github&style=flat"></a>
  <img alt="GitHub all releases" src="https://img.shields.io/github/downloads/menubar-apps/pullbar/total">
  <img alt="GitHub top language" src="https://img.shields.io/github/languages/top/menubar-apps/pullbar">
  <img alt="GitHub release (with filter)" src="https://img.shields.io/github/v/release/menubar-apps/pullbar">
</p>
  
<p align="center">
<a href="https://apps.apple.com/ca/app/pullbar/id1601913905?mt=12&amp;itsct=apps_box_badge&amp;itscg=30200" style="display: inline-block; overflow: hidden; border-radius: 13px; width: 250px; height: 83px;" data-ol-has-click-handler="&h=42ae61fed6985dfa41e1aec1722a55b5"><img src="https://tools.applemediaservices.com/api/badges/download-on-the-mac-app-store/white/en-us?size=250x83&amp;releaseDate=1659916800" alt="Download on the Mac App Store" style="border-radius: 13px; width: 250px; height: 83px;"></a>
</p>

Native MacOS menubar application to show GitHub Pull Requests in your menu bar! Keep track of created, assigned and review requested Pull Requests:

<p align="center">
  <img width="708" alt="Screen Shot 2022-07-17 at 9 06 36 PM" src="https://user-images.githubusercontent.com/9363150/179432557-f3db115e-fe9d-4f91-ac7c-0d85ce3f9e43.png">
</p>

If you liked the PullBar, check the [PullBar Pro](https://menubar-apps.github.io/#pullbar-pro) - an improved version with more features!

# Features

 - shows pull requests grouped into customizable categories (assigned, created, review requested or any GitHub search query);
 - for each pull request shows title, number, project, author, number of approvals, number of added/deleted lines and how long ago this PR was created;
 - shows an icon on each pull request for its checks: passed (or no checks), running or failed (can be hidden in the **General** tab of Preferences);
 - lists pull requests by creation date, oldest to newest or newest to oldest (**List Order** in the **General** tab of Preferences);
 - **Open all PRs** at the top of the menu opens every listed pull request at once, in the same order, when there is more than one (can be hidden in the **General** tab of Preferences);
 - optionally counts only unique, current approvals: one per reviewer, ignoring those who were asked to review again (Preferences → General → Unique approvals);
 - hold Option while the menu is open, then click a pull request to copy its URL;
 - shows a notification, plays a sound, or both when a new pull request appears in one of your categories (set it up in the **General** tab of Preferences);
 - show check suites information;
 - can split the number next to the menu bar icon by checks status, in GitHub's colors: green for passed (or no checks), yellow for running, red for failed (turn on **Menubar number by checks status** in the **General** tab of Preferences).

# Installation

There are 3 ways of installing the application: 

 - [Mac App Store](https://apps.apple.com/ca/app/pullbar/id1601913905)
 - Homebrew:
    ```shell
    brew tap menubar-apps/menubar-apps
    brew install pullbar
    ```
 - [Download](https://github.com/menubar-apps/PullBar/releases) from github releases

Then [generate](https://github.com/settings/tokens/new?scopes=repo) a github access token (you'll need to have a **repo** scope selected) and paste it in the application preferences:



<p align="center">
  <img width="731" alt="Screenshot 2023-07-09 at 11 08 51 AM" src="https://github.com/menubar-apps/PullBar/assets/9363150/7ee9f73b-ef6e-4a14-8af9-53404f0133c5">
</p>
