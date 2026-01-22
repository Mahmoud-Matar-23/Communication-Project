clc; clear; close all;

%% ========================= 1. READ AUDIO FILES ==========================
% Load two audio files (channels = news + Quran)
[x1, Fs1] = audioread('Short_SkyNewsArabia.wav');
[x2, Fs2] = audioread('Short_QuranPalestine.wav');

% Convert stereo audio to mono by summing channels
x1 = sum(x1, 2);
x2 = sum(x2, 2);

% Make both signals the same length (padding with zeros)
L = max(length(x1), length(x2));
x1(end+1:L) = 0;
x2(end+1:L) = 0;

Fs = Fs1;   % Assume both have the same sampling rate
t = (0:L-1)'/Fs;

%% ========================== 2. INTERPOLATION =============================
% Increase sampling rate to support high carrier frequencies
InterpFactor = 10;

% Upsample both signals
x1u = interp(x1, InterpFactor);
x2u = interp(x2, InterpFactor);

% Updated sampling rate after interpolation
Fs_u = Fs * InterpFactor;
t_u = (0:length(x1u)-1)'/Fs_u;

%% ====================== 3. CARRIER FREQUENCIES (DSB-SC) ==================
% Define carrier frequencies for FDM (station 1 & station 2)
F0 = 100e3;         % Base frequency (100 kHz)
DeltaF = 55e3;      % Separation between stations

F1 = F0 + 0*DeltaF; % Carrier for station 1
F2 = F0 + 1*DeltaF; % Carrier for station 2

% Generate carriers
c1 = cos(2*pi*F1*t_u);
c2 = cos(2*pi*F2*t_u);

% DSB-SC modulation (multiply signal with carrier)
s1 = x1u .* c1;
s2 = x2u .* c2;

% Combine both stations → FDM signal
s_FDM = s1 + s2;

%% ========================== 4. RECEIVER SELECTS STATION 1 =================

%%%%%%%%%%%%%%%%%%%%% RF BAND-PASS FILTER %%%%%%%%%%%%%%%%%%%%%%
% Filter around station 1 carrier to isolate it from FDM
RFcenter = F1;
BW = 10e3; % Approx audio bandwidth

BP_RF = designfilt('bandpassfir','FilterOrder',500, ...
    'CutoffFrequency1',RFcenter-BW,'CutoffFrequency2',RFcenter+BW, ...
    'SampleRate',Fs_u);

RF_out = filter(BP_RF, s_FDM);

%%%%%%%%%%%%%%%%%%%%%%%% MIXER + LO %%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Mix down from RF to IF frequency
F_IF = 27.5e3;      % Intermediate Frequency (IF)
F_LO = F1 + F_IF;   % LO that shifts RF → IF
LO = cos(2*pi*F_LO*t_u);

mixed1 = RF_out .* LO;   % First mixing stage

%%%%%%%%%%%%%%%%%%%%% IF BAND-PASS FILTER %%%%%%%%%%%%%%%%%%%%%%
% Filter the IF signal to remove unwanted mixing products
BP_IF = designfilt('bandpassfir','FilterOrder',500, ...
    'CutoffFrequency1',F_IF-10e3,'CutoffFrequency2',F_IF+10e3,...
    'SampleRate',Fs_u);

IF_out = filter(BP_IF, mixed1);

%%%%%%%%%%%%%%%%%%%%%%%% BASEBAND DETECTION %%%%%%%%%%%%%%%%%%%%%
% Mix down from IF to baseband (audio)
LO2 = cos(2*pi*F_IF*t_u);
mixed2 = IF_out .* LO2;

% Low-pass filter to extract audio (0–10 kHz)
LP = designfilt('lowpassfir','FilterOrder',500, ...
    'CutoffFrequency',10e3,'SampleRate',Fs_u);

audio_out = filter(LP, mixed2);

% Downsample to the original sampling rate for playback
audio_final = downsample(audio_out, InterpFactor);

%% =============================== 5. LISTEN ===============================
% Play the recovered audio
sound(audio_final, Fs);

%% ========================== 6. PLOT SPECTRA ==============================
% Prepare frequency axis
N = length(audio_out);

f = linspace(-Fs_u/2, Fs_u/2, N)/1000;         % frequency in kHz

% Plot different spectra for analysis

figure;
plot(f, abs(fftshift(fft(x1u))));
title('Spectrum of First sound before modulating ');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(x2u))));
title('Spectrum of Second sound before modulating ');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(s1))));
title('Spectrum of First sound Modulated Signal');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(s2))));
title('Spectrum of Second sound Modulated Signal');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(s_FDM))));
title('Spectrum of FDM Signal');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(RF_out))));
title('Spectrum After RF Filter');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(mixed1))));
title('Spectrum After Mixer 1');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(IF_out))));
title('Spectrum After IF Filter');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(mixed2))));
title('Spectrum After Mixer 2');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');

figure;
plot(f, abs(fftshift(fft(audio_out))));
title('Spectrum After LPF (Audio)');
xlabel('Frequency (KHz)'); ylabel('|X(f)|');






