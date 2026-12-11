/*
    Bresenham Line Drawing with a Bitmap Image

    This program creates a 256 x 256, 8-bit bitmap image and draws a line
    between two user-defined coordinates using Bresenham's line-drawing
    algorithm.

    The line calculations are performed using 32-bit Intel inline assembly.
    The program determines the major direction of the line, calculates each
    pixel position using integer arithmetic, and writes the resulting line
    directly into the bitmap's pixel array.

    Concepts demonstrated:
    - Creating and writing an 8-bit bitmap file
    - Using a color palette
    - Validating coordinate input
    - Using 32-bit Intel inline assembly
    - Calculating pixel locations in a 2D array
    - Implementing Bresenham's line-drawing algorithm
    - Using integer error calculations to draw a line
*/


#include <iostream>
#include <filesystem>
#include <fstream>
#include <string>
#include <sstream>
#include "windows.h"
#include "CALatLong.h"

using namespace std;
// The following defines the size of the square image in pixels.
#define IMAGE_SIZE 1000
#define FILE_NAME "Huynh.bmp"
#define TEST_FILE "Nov28_2026_Earthquake.txt" /// <===== ADD TEST FILE HERE !!!!

// Based on CS230Week5A.cpp
class BitMap {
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

        // Initialize the member palette that main() writes to the BMP.
        for (char& byte : colorTable) {
            byte = 0;
        }

        j = 1 * 4;  // Yellow: blue = 0, green = 255, red = 255
        colorTable[j + 1] = 255;
        colorTable[j + 2] = 255;

        j = 2 * 4;  // Light green: blue = 144, green = 238, red = 144
        colorTable[j] = 144;
        colorTable[j + 1] = 238;
        colorTable[j + 2] = 144;

	}

    //==============   Method Prototype   ===========================
    void drawCoastline();
    bool drawEarthquakes(const string& testFile);

};

//==============   Prototypes   ===========================
void plotLine(char bits[][IMAGE_SIZE],int x1, int y1, int x2, int y2);
bool isValid(int x0, int y0, int x1, int y1);

//==============**************   Main   **************===========================

int main() {

    // Moved this into a class because main was too cluttered
    BitMap bm;

    // create output object
	ofstream bmpOut(FILE_NAME, ios::out + ios::binary);
	if (!bmpOut) {
		cout << "...could not open file, ending.";
		return -1;
	}

	// draw line
	//plotLine(bm.bits, x0, y0, x1, y1);
    bm.drawCoastline();

    // Test quake marker at (x = 5, y = 346).
    bm.drawCoastline();
    if (!bm.drawEarthquakes(TEST_FILE)) {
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

    cout << "Saved to: \n" << std::filesystem::absolute(FILE_NAME).string() << '\n';

	return 0;
}


//***************************    Function definitions   *****************************

void BitMap::drawCoastline() {

    const double north = 34.500;
    const double south = 33.500;
    const double west = -118.500;
    const double east = -117.500;

    for (int i = 1; i < CALatLong_Count; ++i) {
        // Skip this pair if either endpoint is outside the map.


        if (CALatLong[i - 1][0] < south || CALatLong[i - 1][0] > north ||
            CALatLong[i - 1][1] < west || CALatLong[i - 1][1] > east ||
            CALatLong[i][0] < south || CALatLong[i][0] > north ||
            CALatLong[i][1] < west || CALatLong[i][1] > east) {
            continue;
        }

        int x0 = (CALatLong[i - 1][1] - west) * IMAGE_SIZE;
        int y0 = (CALatLong[i - 1][0] - south) * IMAGE_SIZE;
        int x1 = (CALatLong[i][1] - west) * IMAGE_SIZE;
        int y1 = (CALatLong[i][0] - south) * IMAGE_SIZE;

        // A point on the north or east edge can map to 1000.
        if (x0 == IMAGE_SIZE) x0 = IMAGE_SIZE - 1;
        if (y0 == IMAGE_SIZE) y0 = IMAGE_SIZE - 1;
        if (x1 == IMAGE_SIZE) x1 = IMAGE_SIZE - 1;
        if (y1 == IMAGE_SIZE) y1 = IMAGE_SIZE - 1;

        plotLine(bits, x0, y0, x1, y1);
    }
}

bool BitMap::drawEarthquakes(const string& testFile) {
    ifstream input(testFile);
    if (!input) {
        cerr << "Could not open " << testFile << '\n';
        return false;
    }

    string line;
    while (getline(input, line)) {
        istringstream record(line);
        double magnitude, lat, lon;
        string date, time;
        char north, west;

        // Read 33.846N as 33.846 and 'N', and 118.495W as 118.495 and 'W'.
        if (!(record >> magnitude >> date >> time >> lat >> north >> lon >> west)
            || north != 'N' || west != 'W') {
            continue;
        }

        lon = -lon;
        if (lat < 33.500 || lat > 34.500 ||
            lon < -118.500 || lon > -117.500) {
            continue;
        }

        int x = (lon - (-118.500)) * IMAGE_SIZE;
        int y = (lat - 33.500) * IMAGE_SIZE;

        if (x == IMAGE_SIZE) x = IMAGE_SIZE - 1;
        if (y == IMAGE_SIZE) y = IMAGE_SIZE - 1;

        // Draw the same 3 × 3 marker, but stay inside the bitmap.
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

// Validate input range        ---------------------------------------------------------
bool isValid(int x0, int y0, int x1, int y1) {
    bool result = true;

    int inputs[4] = { x0, y0, x1, y1 };

    for (int value : inputs) {
        if (value < 0 || value >= IMAGE_SIZE) {
            cout << "Value " << value << " out of range, ending.\n";
            result = false;
        }
    }

    return result;
}

void plotLine(char bits[][IMAGE_SIZE], int x0, int y0, int x1, int y1) {
    const int dx = abs(x1 - x0);
    const int dy = abs(y1 - y0);
    const int stepX = (x0 < x1) ? 1 : -1;
    const int stepY = (y0 < y1) ? 1 : -1;
    int error = dx - dy;

    while (true) {
        bits[y0][x0] = 1;  // Palette index for the line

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
