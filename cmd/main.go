package main

import (
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"

	"github.com/getlantern/systray"
	"github.com/go-vgo/robotgo"
	"github.com/kirsle/configdir"
	"github.com/prashantgupta24/automatic-mouse-mover/assets/icon"
	"github.com/prashantgupta24/automatic-mouse-mover/pkg/mousemover"
	log "github.com/sirupsen/logrus"
)

const (
	appVersion = "1.4.0"
	repoURL    = "https://github.com/MahdiKeshavarz/automatic-mouse-mover"
	aboutTitle = "Automatic Mouse Mover " + appVersion + " (Universal)"
	aboutText  = "Keeps your Mac awake by gently nudging the cursor whenever you step away.\n\n" +
		"This Universal edition runs natively on Apple Silicon and Intel Macs, " +
		"with no Rosetta needed. It was rebuilt in December 2026 by Mahdi Keshavarz, " +
		"working together with Claude (Anthropic): new dependencies, a Universal " +
		"build, code signing and a refreshed guide.\n\n" +
		"Original app by Prashant Gupta, with thanks to every contributor.\n" +
		"MIT License."
)

// showAbout displays the About dialog and opens the project page if asked.
func showAbout() {
	if robotgo.Alert(aboutTitle, aboutText, "Open on GitHub", "Close") {
		if err := exec.Command("open", repoURL).Start(); err != nil {
			log.Errorf("could not open %s: %v", repoURL, err)
		}
	}
}

type AppSettings struct {
	Icon string `json:"icon"`
}

var configPath = configdir.LocalConfig("amm")
var configFile = filepath.Join(configPath, "settings.json")

func main() {
	systray.Run(onReady, onExit)
}

func setIcon(iconName string, configFile string) {
	switch {
	case iconName == "mouse":
		systray.SetIcon(icon.Data)
	case iconName == "cloud":
		systray.SetIcon(icon.CloudIcon)
	case iconName == "man":
		systray.SetIcon(icon.ManIcon)
	case iconName == "geometric":
		systray.SetIcon(icon.GeometricIcon)
	default:
		systray.SetIcon(icon.Data)
	}
	if configFile != "" {
		var settings AppSettings
		settings = AppSettings{iconName}
		fh, _ := os.Create(configFile)
		defer fh.Close()

		encoder := json.NewEncoder(fh)
		encoder.Encode(settings)
	}
}

func onReady() {
	go func() {
		err := configdir.MakePath(configPath)
		if err != nil {
			panic(err)
		}
		var settings AppSettings
		settings = AppSettings{"mouse"}

		if _, err = os.Stat(configFile); os.IsNotExist(err) {
			fh, err := os.Create(configFile)
			if err != nil {
				panic(err)
			}
			defer fh.Close()
			encoder := json.NewEncoder(fh)
			encoder.Encode(settings)

		} else {
			fh, err := os.Open(configFile)
			if err != nil {
				panic(err)
			}
			defer fh.Close()

			decoder := json.NewDecoder(fh)
			decoder.Decode(&settings)
		}
		setIcon(settings.Icon, "")

		about := systray.AddMenuItem("About AMM", "About Automatic Mouse Mover")
		systray.AddSeparator()
		ammStart := systray.AddMenuItem("Start", "start the app")
		ammStop := systray.AddMenuItem("Stop", "stop the app")

		icons := systray.AddMenuItem("Icons", "icon of the app")
		mouse := icons.AddSubMenuItem("Mouse", "Mouse icon")
		mouse.SetIcon(icon.Data)
		cloud := icons.AddSubMenuItem("Cloud", "Cloud icon")
		cloud.SetIcon(icon.CloudIcon)
		man := icons.AddSubMenuItem("Man", "Man icon")
		man.SetIcon(icon.ManIcon)
		geometric := icons.AddSubMenuItem("Geometric", "Geometric")
		geometric.SetIcon(icon.GeometricIcon)

		ammStop.Disable()
		systray.AddSeparator()
		mQuit := systray.AddMenuItem("Quit", "Quit the whole app")
		// Sets the icon of a menu item. Only available on Mac.
		//mQuit.SetIcon(icon.Data)
		mouseMover := mousemover.GetInstance()
		mouseMover.Start()
		ammStart.Disable()
		ammStop.Enable()
		for {
			select {
			case <-ammStart.ClickedCh:
				log.Infof("starting the app")
				mouseMover.Start()
				ammStart.Disable()
				ammStop.Enable()

			case <-ammStop.ClickedCh:
				log.Infof("stopping the app")
				ammStart.Enable()
				ammStop.Disable()
				mouseMover.Quit()

			case <-mQuit.ClickedCh:
				log.Infof("Requesting quit")
				mouseMover.Quit()
				systray.Quit()
				return
			case <-mouse.ClickedCh:
				setIcon("mouse", configFile)
			case <-cloud.ClickedCh:
				setIcon("cloud", configFile)
			case <-man.ClickedCh:
				setIcon("man", configFile)
			case <-geometric.ClickedCh:
				setIcon("geometric", configFile)
			case <-about.ClickedCh:
				log.Infof("Requesting about")
				go showAbout()
			}
		}

	}()
}

func onExit() {
	// clean up here
	log.Infof("Finished quitting")
}
