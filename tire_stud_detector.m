clear; clc; close all;

imageFiles = {'studded_tire.jpeg', 'summer_tire.jpg'};

for i = 1:numel(imageFiles)

    % ---------- 1) Read & resize ----------
    I = imread(imageFiles{i});
    I = imresize(I, 0.5);

    % ---------- 2) Convert to grayscale ----------
    if size(I,3) == 3
        Igray = rgb2gray(I);
    else
        Igray = I;
    end

    % ---------- 3) Create tire mask ----------
    TIRE_THRESHOLD = 100;
    tireMask = Igray < TIRE_THRESHOLD;
    tireMask = imfill(tireMask, 'holes');
    tireMask = bwareaopen(tireMask, 500);
    tireArea = sum(tireMask(:));

    % ---------- 4) Candidate studs ----------
    BRIGHT_THRESHOLD = 150;
    Ismooth = imgaussfilt(Igray, 0.8);
    cand = (Ismooth > BRIGHT_THRESHOLD) & tireMask;
    cand = bwareaopen(cand, 3);
    cand = imclose(cand, strel('disk', 1));
    cand = imfill(cand, 'holes');

    % ---------- 5) Connected components ----------
    CC = bwconncomp(cand);
    stats = regionprops(CC, 'Area', 'Perimeter', 'Eccentricity');

    % ---------- 6) Filter candidates ----------
    studMask = false(size(cand));
    studCount = 0;

    minA = 4;
    maxA = 120;
    minCirc = 0.6;
    maxEcc = 0.85;

    for k = 1:numel(stats)
        A = stats(k).Area;
        P = stats(k).Perimeter;
        E = stats(k).Eccentricity;
        circ = 4*pi*A / (P^2 + eps);

        if A >= minA && A <= maxA && circ >= minCirc && E <= maxEcc
            studCount = studCount + 1;
            studMask(CC.PixelIdxList{k}) = true;
        end
    end

    % ---------- 7) Decision rule ----------
    density = studCount / tireArea;
    isStudded = (studCount > 10);
    fprintf('%s: studs = %d, density = %.5f\n', imageFiles{i}, studCount, density);

    % ---------- 8) Visualization ----------
    figure;
    subplot(1,3,1);
    imshow(I); title(sprintf('Input: %s', imageFiles{i}), 'Interpreter','none');

    subplot(1,3,2);
    imshow(cand); title('Candidate studs (binary)');

    subplot(1,3,3);
    imshow(I); hold on;
    visboundaries(studMask, 'LineWidth', 0.7);
    if isStudded
        title(sprintf('STUDDED TIRE (studs: %d)', studCount));
    else
        title(sprintf('NON-STUDDED TIRE (studs: %d)', studCount));
    end
end