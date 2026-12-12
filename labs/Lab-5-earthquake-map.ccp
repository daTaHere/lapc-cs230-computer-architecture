/*
    South Bay Earthquake Map
    Language: C++

    This progoram generates a 1000 x 1000, 8-bit BMP image displaying earthquake
    epicenters in the South Bay region of Southern California.

    This program builds on Lab 2, porting Bresenham's line-drawing
    algorithm from Intel inline assembly to C++.

    Key features:
    - Renders the California coastline from geographic coordinates.
    - Parses earthquake records without assuming a fixed record count.
    - Validates geographic boundaries and converts coordinates to pixels.
    - Renders earthquake epicenters as 3 x 3 light-green markers.
    - Uses static storage to avoid stack overflow.
    - Generates a BMP image using an indexed color palette.

    Output: daTaHere.BMP

    GitHub:
    https://github.com/daTaHere/lapc-cs230-computer-architecture
*/

#include <cmath>
#include <iostream>
#include <filesystem>
#include <fstream>
#include <string>
#include <sstream>
#include "windows.h"
#include "CALatLong.h"

using namespace std;

// The following defines the size of the square image in pixels.
#define IMAGE_SIZE 1000 // <--- resize to 1000 X 1000
#define FILE_NAME "daTaHere.BMP"
#define TEST_FILE "Nov28_2026_Earthquake.txt" /// <===== ADD TEST FILE HERE !!!!*************

// Based on CS230Week5A.cpp
class BitMap {
private:
    // Boundry constrains are const and belong to object
    const double north = 34.500;
    const double south = 33.500;
    const double west = -118.500;
    const double east = -117.500;
    
    bool isWithinMapArea(double lat, double lon);

public:
	// refer to the Wikipedia entry for BMP file format:
	// https://en.wikipedia.org/wiki/BMP_file_format
	BITMAPFILEHEADER bmfh;
	BITMAPINFOHEADER bmih;
	char colorTable[1024];
	char bits[IMAGE_SIZE][IMAGE_SIZE] = { 0 };

	BitMap() {
		int i, j;
		bmfh.bfType = 0x4d42;
		bmfh.bfReserved1 = 0;
		bmfh.bfReserved2 = 0;
		bmfh.bfOffBits = sizeof(bmfh) + sizeof(bmih) + sizeof(colorTable);
		bmfh.bfSize = bmfh.bfOffBits + sizeof(bits);

		bmih.biSize = 40;
		bmih.biWidth = IMAGE_SIZE;
		bmih.biHeight = IMAGE_SIZE;
		bmih.biPlanes = 1;
		bmih.biBitCount = 8;
		bmih.biCompression = 0;
		bmih.biSizeImage = 0;
		bmih.biXPelsPerMeter = 2835; // magic number, see Wikipedia entry
		bmih.biYPelsPerMeter = 2835;
		bmih.biClrUsed = 256;
		bmih.biClrImportant = 0;

        // Initialize color palette to black
        for (i = 0; i < 1024; ++i) {
            colorTable[i] = 0;
        }

        j = 1 * 4;  // Yellow: blue = 0, green = 255, red = 255
        colorTable[j + 1] = 255;
        colorTable[j + 2] = 255;

        j = 2 * 4;  // Light green: blue = 144, green = 238, red = 144
        colorTable[j] = 144;
        colorTable[j + 1] = 238;
        colorTable[j + 2] = 144;

	}

    //====================   Method Prototype   ===========================
    void drawCoastline();
    bool drawEarthquakes(const string& testFile);

};

//====================   Prototypes   ===========================
void plotLine(char bits[][IMAGE_SIZE],int x1, int y1, int x2, int y2);
int lonToX(double lon, double west);
int latToY(double lat, double south);

//==============**************   Main   **************===========================

int main() {

    // Instantiate BitMap obj and move off stack ===>  dataset is large (virtual memory)
    static BitMap bm;

    // Draw Coastline Border
    bm.drawCoastline();

    if (!bm.drawEarthquakes(TEST_FILE)) {
        return -1;
    }

    // Create output object
    ofstream bmpOut(FILE_NAME, ios::out + ios::binary);

	if (!bmpOut) {
		cout << "...could not open file, ending.";
		return -1;
	}

	// Write out the bit map.
	char* workPtr;
	workPtr = (char*)&bm.bmfh;
	bmpOut.write(workPtr, 14);
	workPtr = (char*)&bm.bmih;
	bmpOut.write(workPtr, 40);
	workPtr = &bm.colorTable[0];
	bmpOut.write(workPtr, sizeof(bm.colorTable));
	workPtr = &bm.bits[0][0];
	bmpOut.write(workPtr, sizeof(bm.bits));
	bmpOut.close();

    if (!bmpOut) {
        cerr << "Could not finish writing " << FILE_NAME << '\n';
        return -1;
    }

    // File should be in pwd ---- output absoulute path
    cout << "Saved to: \n" << std::filesystem::absolute(FILE_NAME).string() << '\n';

	return 0;
}


//***************************    Function Def   *****************************

// ===================  Class Method Def  ======================

// Helper validate that coords are inside map boundaries
bool BitMap::isWithinMapArea(double lat, double lon) {
    return lat >= south && lat <= north && lon >= west && lon <= east;
}
// Renders Coastline Border in Yellow
void BitMap::drawCoastline() {
    /*
        Schema Example:
            CALatLong = {
                {latitude, longitude},
                {latitude, longitude},
                ...
    };
 */

    for (int i = 1; i < CALatLong_Count; ++i) {

        // Extract prev and curr position data
        double lat0 = CALatLong[i - 1][0];
        double lon0 = CALatLong[i - 1][1];
        double lat1 = CALatLong[i][0];
        double lon1 = CALatLong[i][1];

        // Skip segments outside boundary
        if (!this->isWithinMapArea(lat0, lon0) ||
            !this->isWithinMapArea(lat1, lon1)) {
            continue;
        }
        // Convert lat and lon to x/y coords
        int x0 = lonToX(lon0, this->west);
        int y0 = latToY(lat0, this->south);
        int x1 = lonToX(lon1, this->west);
        int y1 = latToY(lat1, this->south);

        // Draw segment
        plotLine(bits, x0, y0, x1, y1);
    }
}

// Renders epicenter location as a 3 x 3 light-green plot
bool BitMap::drawEarthquakes(const string& testFile) {
    /*   
       Schema Example: 
       testFile = [
                record: {    
                        "magnitude": 1.8,
                        "date": "2026/11/30",
                        "time": "02:42:21",
                        "lat": 33.846,
                        "north": "N",
                        "lon": 118.495,
                        "west": "W"
                    },...........
             ]
    */

    // Read Earthquake data
    ifstream input(testFile);
    if (!input) {
        cerr << "Could not open " << testFile << '\n';
        return false;
    }

    string line;
    // Parse data
    while (getline(input, line)) {
        istringstream record(line);
        double magnitude, lat, lon;
        string date, time;
        char north, west;

        if (!(record >> magnitude >> date >> time >> lat >> north >> lon >> west)
            || north != 'N' || west != 'W') {
            continue;
        }
        // Negate lon value
        lon = -lon;
        // Skip data outside boundary
        if (!this->isWithinMapArea(lat, lon)) {
            continue;
        }

        // Convert lat and lon to pixel coords
        int x = lonToX(lon, this->west);
        int y = latToY(lat, this->south);

        // Render epicenter plot
        for (int row = y - 1; row <= y + 1; ++row) {
            for (int col = x - 1; col <= x + 1; ++col) {
                if (row >= 0 && row < IMAGE_SIZE && col >= 0 && col < IMAGE_SIZE) {
                    bits[row][col] = 2;
                }
            }
        }
    }

    return true;
}

// ============  Coordinate conversion helpers   ==========================
int lonToX(double lon, double west) {
    int x = static_cast<int>(abs(west - lon) * IMAGE_SIZE);
    return x == IMAGE_SIZE ? IMAGE_SIZE - 1 : x;
}
int latToY(double lat, double south) {
    int y = static_cast<int>((lat - south) * IMAGE_SIZE);
    return y == IMAGE_SIZE ? IMAGE_SIZE - 1 : y;
}

// =================    Bresenham calculation logic ( refactored in C++ ) =======================
void plotLine(char bits[][IMAGE_SIZE], int x0, int y0, int x1, int y1) {
    const int dx = abs(x1 - x0);
    const int dy = abs(y1 - y0);
    const int stepX = (x0 < x1) ? 1 : -1;
    const int stepY = (y0 < y1) ? 1 : -1;
    int error = dx - dy;

    while (true) {
        bits[y0][x0] = 1;  // Change pixel to Yellow

        if (x0 == x1 && y0 == y1) {
            break;
        }

        const int twiceError = 2 * error;

        if (twiceError >= -dy) {
            error -= dy;
            x0 += stepX;
        }

        if (twiceError <= dx) {
            error += dx;
            y0 += stepY;
        }
    }
}
