
(function() {

    /* Sound Settings */

    let soundEnabled = false;

    let audioContext = null;

    let previousMood =
        document.querySelector(".mood-list span.active")
            ?.id ?? null;

    const soundButton =
        document.getElementById("sound-toggle");


    /* Different Sounds for Each Mood */

    const moodSounds = {
        HAPPY: [523, 659, 784],
        TIRED: [440, 349, 262],
        HUNGRY: [330, 262, 330],
        FEVERISH: [660, 440, 660],
        SCARED: [880, 660, 880],
        WORRIED: [440, 494, 440],
        SLEEPING: [262, 196]
    };


    /* Play Sound */

    function playMoodSound(mood) {

        if (!soundEnabled || !audioContext
            || audioContext.state !== "running") {
            return;
        }

        const notes = moodSounds[mood];

        if (!notes) {
            return;
        }

        notes.forEach(function(frequency, index) {

            const oscillator =
                audioContext.createOscillator();

            const gain =
                audioContext.createGain();

            const start =
                audioContext.currentTime + index * 0.16;

            oscillator.type = "sine";

            oscillator.frequency.value = frequency;

            gain.gain.setValueAtTime(0.035, start);

            gain.gain.exponentialRampToValueAtTime(
                0.001, start + 0.14
            );

            oscillator.connect(gain);

            gain.connect(audioContext.destination);

            oscillator.start(start);

            oscillator.stop(start + 0.15);

        });

    }


    /* Enable or Mute Sound */

    soundButton.addEventListener("click", async function() {

        if (soundEnabled) {

            soundEnabled = false;

            soundButton.textContent = "🔇 Enable Sound";

            soundButton.setAttribute("aria-pressed", "false");

            return;

        }

        try {

            if (!audioContext) {

                audioContext = new AudioContext();

            }

            await audioContext.resume();

            soundEnabled = true;

            soundButton.textContent = "🔊 Mute Sound";

            soundButton.setAttribute("aria-pressed", "true");

        } catch (error) {

            soundButton.textContent = "Sound unavailable";

        }

    });


    /* Detect Mood Changes */

    const observer = new MutationObserver(function() {

        const active =
            document.querySelector(".mood-list span.active");

        const currentMood = active?.id ?? null;

        if (currentMood !== previousMood) {

            previousMood = currentMood;

            if (currentMood) {

                playMoodSound(currentMood);

            }

        }

    });

    observer.observe(
        document.querySelector(".mood-list"),
        {
            subtree: true,
            attributes: true,
            attributeFilter: ["class"]
        }
    );


    /* Time-of-Day Greetings */

    function updateGreeting() {

        const hour = new Date().getHours();

        let period;

        if (hour >= 5 && hour < 12) {

            period = "morning";

        } else if (hour >= 12 && hour < 17) {

            period = "afternoon";

        } else if (hour >= 17 && hour < 22) {

            period = "evening";

        } else {

            period = "night";

        }

        document.getElementById("time-greeting")
            .textContent = greetings[period];

    }

    updateGreeting();

    setInterval(updateGreeting, 60000);

})();
