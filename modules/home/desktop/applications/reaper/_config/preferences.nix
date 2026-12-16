{
  reaperFlake,
  reaperGeneral,
  reaperAppearance,
  reaperMouse,
  reaperEditingBehavior,
  ...
}: {
  programs.reaper = {
    preferences = {
      general = {
        startupSettings = {
          openProjectOnStartup = reaperGeneral.openProjectOnStartup.prompt;
          createNewProjectTabWhenOpeningMedia = true;
          skipAnimation = false;
          showSplashScreenOnStartup = true;
        };

        advancedUiSystemTweaks = {
          customSplashScreenImage = "${reaperFlake}/docs/assets/logo.png";
          roundedMacosButtons = true;
          useLargerListViewMarginsOnBigSur = true;
          mainWindowFullscreenButtonUsesReaperNativeFullscreen = false;
          allowRetinaDrawing = true;
          allowMacosDarkMode = true;
        };

        undo = {
          maximumUndoMemory = 512;
          saveHistoryWithProjectFiles = true;
        };

        keyboardMultitouch.multitouch = {
          swipe = {
            enable = true;
            suppressInertia = false;
            reverse = false;
            gearing = 0.5;
          };
          zoom = {
            enable = true;
            suppressInertia = true;
            reverse = false;
            gearing = 0.5;
          };

          reverseVerticalScroll = false;
          reverseHorizontalScroll = true;

          ignoreNewGestureAfterGestureMilliseconds = 100;
          ignoreScrollAfterGestureMilliseconds = 100;
        };
      };

      project = {
        projectLoading = {
          lookForProjectMediaInProjectDirectoryBeforeQualifiedPath = true;
        };
      };

      project = {
        trackSendDefaults = {
          # trackVolumeFaderGain = -10.0;
          mainParentSend = true;
          showInMixer = true;
        };

        backups = {
          whenSaving = {
            preservePreviouslySavedVersionOfProjectAsProjectRppBak = false;
            preserveAllPreviouslySavedVersionsOfProjectInOneLargeProjectRppBak = false;
            preservePreviouslySavedVersionsOfProjectAsProjectTimestampRppBak = {
              enable = true;
              saveTimestampedBackupsToBackupsProjectSubdirectory = true;
              limitBackupsToMostRecent = {
                enable = true;
                count = 50;
                unit = "copies";
              };
            };
          };

          autoSave = {
            autoSaveToTimestampedFileInProjectDirectory = {
              enable = true;
              saveAutoSavedProjectBackupsToAutoSavesProjectSubdirectory = true;

              limitAutoSavedBackupsToMostRecent = {
                enable = true;
                count = 50;
                unit = "copies";
              };
            };

            autoSaveUnsavedProjectsToTemporaryFile = true;
            autoSaveInterval = {
              minutes = 5;
              mode = "whenNotRecording";
            };
          };
        };
      };

      appearance = {
        trackControlPanels = {
          setTrackLabelBackgroundToCustomTrackColors = true;
          tintTrackPanelBackgrounds = false;
          alignTcpControlsWhenTrackIconsOrFixedItemLanesAreUsed = true;

          showFxInserts = true;
          showSends = true;
          groupSendsWithFxInserts = false;
          groupFxParametersWithInserts = true;

          trackGroupingIndicators = reaperAppearance.trackControlPanels.trackGroupingIndicators.ribbons;
          folderCollapseButtonCyclesTrackHeights = reaperAppearance.trackControlPanels.folderCollapseButtonCyclesTrackHeights.normalHidden;
          fixedLaneCollapseButtonChangesDisplay = reaperAppearance.trackControlPanels.fixedLaneCollapseButtonChangesDisplay.oneManyLanes;
        };

        zoomScrollOffset = {
          verticalZoomCenter = reaperAppearance.zoomScrollOffset.zoomCenter.vertical.lastSelectedTrack;
          maximumVerticalZoom = 0.90;
          envelopeLaneVerticalZoom = 0.5;
          horizontalZoomCenter = reaperAppearance.zoomScrollOffset.zoomCenter.horizontal.mouseCursor;

          limitHorizontalZoomScrollToProjectStart = true;
          verticalScrollStep = {
            unit = reaperAppearance.zoomScrollOffset.verticalScrollStep.units.trackHeight;
            trackHeight = 0.5;
            arrangeViewHeight = 0.1;
          };
          disableMousewheelVerticalZoomForTracksThatArePinnedInArrangeView = true;
          overlappingMediaItems = {
            offset = 100;
            drawAsOpaque = true;
            arrangeInCreationOrder = false;
          };
        };
      };

      editingBehavior = {
        linkLoopPointsToTimeSelection = false;

        mouseModifiers = {
          importedContexts = with reaperMouse; [
            contexts.arrange.middleDrag
            contexts.midiPianoRoll.leftClick
          ];

          contexts = with reaperMouse;
            merge [
              (set contexts.arrange.middleDrag modifiers.none (mouse 9))
              (set contexts.midiPianoRoll.leftClick modifiers.none (mouse 4))
            ];
        };
        midiEditor = {
          oneMidiEditorPer = reaperEditingBehavior.midiEditorPer.project;
          behaviorForOpenItemsInBuiltInMidiEditor = reaperEditingBehavior.openItemsInBuiltInMidiEditor.openAllSelectedMidiItems;
          whenUsingOneMidiEditorPerProject = {
            activeMidiItemFollowsSelectionChangesInArrangeView = {
              enable = true;
              type = reaperEditingBehavior.arrangeSelection.mediaItem;
            };
            selectionIsLinkedToVisibility = true;
            selectionIsLinkedToEditability = true;
            closeEditorWhenTheActiveItemIsDeletedInTheArrangeView = false;
          };
          avoid = {
            settingItemsOnOtherTracksEditable = true;
            settingItemsOnNonPlayingLanesVisible = true;
          };
          doubleClickOutsideTheBoundsOfAnyMediaItemToExtendTheNearestMedia = false;
        };
      };

      plugIns = {
        vst.searchPaths = [
          "/run/current-system/sw/Library/Audio/Plug-Ins/VST"
          "/run/current-system/sw/Library/Audio/Plug-Ins/VST3"
        ];
        clap.searchPaths = ["/run/current-system/sw/Library/Audio/Plug-Ins/clap"];
        reascript.python.enable = true;
      };
    };
    windows.transport.centerTransportControls = true;

    ini.files."reaper-themeconfig.ini"."Reapertips Theme".__coloradjust = "1.00000000 -31 -15 0 256 192";
  };
}
