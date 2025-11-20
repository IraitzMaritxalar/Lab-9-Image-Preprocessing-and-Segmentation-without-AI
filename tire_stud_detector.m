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
    % Tire is dark → threshold low intensities
    tireMask = Igray < 120;      % adjustable threshold

    % Clean mask
    tireMask = imfill(tireMask, 'holes');
    tireMask = bwareaopen(tireMask, 500);  % remove small blobs

    % ---------- 4) Candidate studs ----------
    % studs are bright points inside the tire
    cand = (Igray > 180) & tireMask;

    % Smooth to reduce noise
    cand = imgaussfilt(double(cand), 1) > 0.3;

    % Extra cleaning
    cand = bwareaopen(cand, 3);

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

        if P == 0
            circ = 0;
        else
            circ = 4*pi*A / (P^2); % circularity measure
        end

        if (A > minA && A < maxA && circ > minCirc && E < maxEcc)
            studCount = studCount + 1;
            studMask(CC.PixelIdxList{k}) = true;
        end
    end

    % ---------- 7) Decision rule ----------
    tireArea = sum(tireMask(:));
    density = studCount / tireArea;

    isStudded = studCount > 10;   % simple threshold

    % ---------- 8) Visualization ----------
    figure('Name', imageFiles{i});
    subplot(1,3,1);
    imshow(I);
    title(sprintf('Input: %s', imageFiles{i}), 'Interpreter','none');

    subplot(1,3,2);
    imshow(cand);
    title('Candidate studs (binary)');

    subplot(1,3,3);
    imshow(I); hold on;
    visboundaries(studMask, 'Color','y','LineWidth',0.7);

    if isStudded
        title(sprintf('STUDDED TIRE (studs: %d)', studCount));
    else
        title(sprintf('NON-STUDDED TIRE (studs: %d)', studCount));
    end

end
