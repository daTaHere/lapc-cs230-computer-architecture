/*
    KNN RGB Lab Assignment 4
    Name: Adam Huynh
    Course: CS 230 – Advanced Computer Architecture
    Section: 20791
    Date completed: 12/09/2026
    Programming environment: MS Visual Studio 2026

    This program refactors the earlier KNN RGB homework to support
    three distance metrics: Euclidean, Manhattan (Taxicab), and Minkowski.

    - Excute logic for nearest color base on users input
    - Prompt user to create raw HTML file
    - Build raw HTML file from template
*/

#include <algorithm>
#include <cmath>
#include <filesystem>
#include <fstream>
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
vector<ColorDistance> buildAndSortList(int& red, int& green, int& blue, char& eq);
bool createHtml();
bool handelExactMatch(int r, int g, int b);
double handleDistance(int dr, int dg, int db, char distanceEq);
double handleEuclideani(int dr, int dg, int db);
double handleManhattan(int dr, int dg, int db);
double handleMinkowski(int dr, int dg, int db);
char validateDistance();
int validateK(const int& K_LIMIT);
void validateRGB(int& red, int& green, int& blue);
void printHelper(int r, int g, int b, const  string& color, double dist = 0.0);
void printHtml(const vector<ColorDistance>& results, int k, char& eq);

//==========================   Main Prog  =============================
int main() {
    const int K_LIMIT = 20;   // <======= Change limit here ***************************
    int red, green, blue, k;
    char distanceEq;
    cout << "CS 230 Color Exercise - Adam Huynh\n\n";

    validateRGB(red, green, blue);
    k = validateK(K_LIMIT);
    distanceEq = validateDistance();

    if (handelExactMatch(red, green, blue)) {
        return 0;
    }
    else {
        vector<ColorDistance> results;

        results = buildAndSortList(red, green, blue, distanceEq);

        cout << "\nNearest colors and distance from your color:\n\n";
        cout << fixed << setprecision(3);

        for (int i = 0; i < k; ++i) {
            const auto& c = colorData[results[i].colorIndex];
            printHelper(c.r, c.g, c.b, c.colorName, results[i].distance);
        }
        if (createHtml()) {
            printHtml(results, k, distanceEq);
        }

    }

    
    return 0;
}

//===========  Function Def  =========================================================

// ====   Calcuate distance with user supplied input ====
double handleDistance(int dr, int dg, int db, char distanceEq) {

    switch (distanceEq) {
    case 'T':
        return handleManhattan(dr, dg, db);
    case 'M':
        return handleMinkowski(dr, dg, db);
    default:
        return handleEuclideani(dr, dg, db);
    }
}

//================= Sort colors =============
vector<ColorDistance> buildAndSortList(int& red, int& green, int& blue, char& eq) {
    vector<ColorDistance> results;

    for (int i = 0; i < colorCount; ++i) {
        int dr = (red - colorData[i].r);
        int dg = green - colorData[i].g;
        int db = blue - colorData[i].b;

        double distance = handleDistance(abs(dr), abs(dg), abs(db), eq);
        results.push_back({ i, distance });
    }
    // Sort by ACSD order
    stable_sort(results.begin(), results.end(),
        [](const ColorDistance& a, const ColorDistance& b) {
            return a.distance < b.distance;
        });
    return results;
}

// Ask users permission to create HTML file
bool createHtml() {
    char answer;

    while (true) {
        cout << "\nCreate Huynh.html? (Y/N): ";
        if (!(cin >> answer)) {
            return false;
        }

        if (answer == 'Y' || answer == 'y') return true;
        if (answer == 'N' || answer == 'n') return false;

        cout << "Please enter Y or N.\n";
    }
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

//==============    Distance Logic  =======================
double handleEuclideani(int dr, int dg, int db) {
    return sqrt(dr * dr + dg * dg + db * db);
}
double handleManhattan(int dr, int dg, int db) {
    return dr + dg + db;
}
double handleMinkowski(int dr, int dg, int db) {
    return cbrt(dr * dr * dr + dg * dg * dg + db * db * db);
}


//=================   Validators ==============================
// Validate users K input
int validateK(const int& K_LIMIT) {
    int k = 0;

    do {
        cout << "\nEnter a \"k\" value for the K-Nearest Neighbors algorithm. "
            << "This must be an odd number less than " << K_LIMIT << ".\n\n";
    } while (!(cin >> k) || k < 1 || k >= colorCount || k >= K_LIMIT || k % 2 == 0);

    return k;
}
// Validate users distance equation choice
char validateDistance() {
    char choice;

    while (true) {
        cout << "Enter 'E' for Euclidean distance, "
            << "'M' for Minkowski distance, "
            << "or 'T' for Manhattan distance:\n";
        cin >> choice;

        if (choice == 'E' || choice == 'M' || choice == 'T') {
            return choice;
        }

        cout << "Invalid choice. Try again.\n";
    }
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

// ===============   Print functions ================================
// Request permission to create raw HTML file
void printHelper(int r, int g, int b, const  string& color, double dist) {
    cout << r << ' ' << g << ' ' << b << "  " << dist << "  " << color << "\n\n";
}

// (Template)  Create HTML file in PWD (current working dir)  
void printHtml(const vector<ColorDistance>& results, int k, char& eq) {
    ofstream out("Huynh.html");
    if (!out) {
        cerr << "Could not open Huynh.html for writing.\n";
        return;
    }

    out << R"(<!DOCTYPE html>
<html>
<head>
<title>Adam Huynh - Nearest Colors</title>
<style>
  header { text-align: center; }
  table { margin: 0 auto; }
  th, td { padding: 4px 10px; text-align: center; }
</style>
</head>
<body>
<header>
  <h1>KNN RGB Lab Assignment 4</h1>
  <p>Adam Huynh | CS 230 - Advanced Computer Architecture</p>
  <p>Los Angeles Pierce College</p>
  <p>You said design it how you want 😉 </p>
</header>
<pre style="width: fit-content; margin: 0 auto 1em; padding: 1em 1.5em;
            background: #101419; color: #59ffa1; font: bold 16px/1.1 monospace;"
     role="img" aria-label="DEFCON">
####   #####  #####   ####   ###   #   #
#   #  #      #      #      #   #  ##  #
#   #  ####   ####   #      #   #  # # #
#   #  #      #      #      #   #  #  ##
####   #####  #       ####   ###   #   #
</pre>
)";
    out << "<div style=\"text-align: center;\">";
    // Conditionally render equation used
    if (eq == 'E') {
        out << "(Euclidean)";
    }
    else if (eq == 'M') {
        out << "(Minkowski)";
    }
    else {
        out << "(Manhattan)";
    }

    out << "</div>\n";
    out << "<table>\n"
        << "<tr><th>R</th><th>G</th><th>B</th><th>Color</th></tr>\n";
    // Render table rows and cols
    for (int i = 0; i < k; ++i) {
        const auto& c = colorData[results[i].colorIndex];
        unsigned int rgb = c.r * 65536u + c.g * 256u + c.b;

        out << "<tr><td>" << c.r
            << "</td><td>" << c.g
            << "</td><td>" << c.b
            << "</td><td width=\"100\" bgcolor=\"#"
            << hex << setw(6) << setfill('0') << rgb
            << dec << setfill(' ')
            << "\">" << c.colorName << "</td></tr>\n";
    }
    out << "</table>\n</body>\n</html>\n";
    out.close();

    if (out) {
        //  --------------------->>>  Should be in your pwd but here is the full path <<< -----------------------------
        cout << "Saved HTML to:\n"
            << filesystem::absolute("Huynh.html").string() << '\n';
    }
    else {
        cerr << "Could not finish writing Huynh.html.\n";
    }
}
