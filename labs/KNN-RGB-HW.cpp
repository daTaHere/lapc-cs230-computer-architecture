/*
    K-Nearest Neighbors RGB Color Search

    This program finds an exact color match or the k closest colors in
    a predefined RGB color table. It reads three RGB values from 0 to 255
    and a positive, odd value of k below the chosen limit.

    The program checks for an exact RGB match first. If none is found,
    it calculates the Euclidean distance from the input color to every
    color in the table. Each result stores the color's table index and
    its calculated distance in a vector.

    The program sorts the results from closest to farthest and displays
    the RGB values, distance, and color name for the first k results.

    Concepts demonstrated:
    - Validating RGB values and the number of neighbors
    - Searching a color table for an exact RGB match
    - Calculating Euclidean distance between two RGB colors
    - Storing color indices and distances in a vector of structs
    - Sorting results by distance while preserving the order of ties
    - Displaying the k closest colors
*/

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
#include "colorTab.h"

using namespace std;

// Color object
struct ColorDistance {
    int colorIndex;
    double distance;
};

//===========  Prototypes  ========================
vector<ColorDistance> buildAndSortList(int& red, int& green, int& blue);
bool handelExactMatch(int r, int g, int b);
int validateK(const int& K_LIMIT);
void validateRGB(int& red, int& green, int& blue);
void printHelper(int r, int g, int b, const  string& color, double dist = 0.0); 



//==========================   Main Prog  =============================
int main() {
    const int K_LIMIT = 20;   // <=== Set limit here 
    int red, green, blue, k;

    cout << "CS 230 Color Exercise - Adam Huynh\n\n";

    validateRGB(red, green, blue);

    k = validateK(K_LIMIT);

    if (handelExactMatch(red, green, blue)) {
        return 0;
    }
    else {
        vector<ColorDistance> results;

        results = buildAndSortList(red, green, blue);

        cout << "\nNearest colors and distance from your color:\n\n";
        cout << fixed << setprecision(3);

        for (int i = 0; i < k; ++i) {
            const auto& c = colorData[results[i].colorIndex];
            printHelper(c.r, c.g, c.b, c.colorName, results[i].distance);
        }
    }

    return 0;
}

//===========  Function Def  ========================

// Calculate distance to every color and sort
vector<ColorDistance> buildAndSortList(int& red, int& green, int& blue) {
    vector<ColorDistance> results;
    // Euclidean logic
    for (int i = 0; i < colorCount; ++i) {
        int dr = red - colorData[i].r;
        int dg = green - colorData[i].g;
        int db = blue - colorData[i].b;

        double distance = sqrt(dr * dr + dg * dg + db * db);
        results.push_back({ i, distance });
    }
    // Sort by ACSD order
    stable_sort(results.begin(), results.end(),
        [](const ColorDistance& a, const ColorDistance& b) {
            return a.distance < b.distance;
        });
    return results;
}

// Output and exit if exact color is in list
bool handelExactMatch(int r, int g, int b) {
    for (int i = 0; i < colorCount; ++i) {
        const auto& c = colorData[i];

        if (c.r == r && c.g == g && c.b == b) {
            cout << "Your color is:\n";
            printHelper(c.r, c.g, c.b, c.colorName);
            return true;
        }
    }

    cout << "Not found\n";
    return false;
}

// Validate users K input
int validateK(const int& K_LIMIT) {
    int k = 0;

    do {
        cout << "\nEnter a \"k\" value for the K-Nearest Neighbors algorithm. "
            << "This must be an odd number less than " << K_LIMIT << ".\n\n";
    } while (!(cin >> k) || k < 1 || k >= K_LIMIT || k % 2 == 0);

    return k;
}

// Vaidate users RGB inputs
void validateRGB(int& red, int& green, int& blue) {
    string line;
    bool isValid = false;

    while (!isValid) {
        cout << "Enter three color values (RGB) in the range of 0 to 255:\n\n";

        int r, g, b;
        cin >> r >> g >> b;

        if (r < 0 || r > 255 || g < 0 || g > 255 || b < 0 || b > 255) {
            cout << "Invalid input. Enter exactly three integers from 0 to 255.\n\n";
            continue;
        }

        red = r;
        green = g;
        blue = b;
        isValid = true;
    }
}

// Formate data and output to console
void printHelper(int r, int g, int b, const  string& color, double dist) {
    cout << r << ' ' << g << ' ' << b << "  " << dist << "  " << color << "\n\n";
}

