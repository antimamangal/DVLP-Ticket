/* 
Title: Class ISOC_TopNavController for aura component ISOC_TopNav
Description: Get top navigation menu from www.internetsociety.org
Author: Henri Wohlfarth
Date: 16 April 2025
Dependencies: ISOC_TopNav.cmp, ISOC_TopNav.cmp-meta.xml, ISOC_TopNavController, ISOC_TopNavController.cls-meta.xml, ISOC_TopNavConroller.cls, ISOC_TopNavConrollerTest.cls, ISOC_TopNavControllerTest.cls-meta.xml, ISOC_TopNav_css.css, isoc_logo_svg.svg
Make sure to enable https://www.internetsociety.org in Remote Site Settings to avoid any cors issues
Settings -> Remote Site Settings
*/

public with sharing class ISOC_TopNavController {

    @AuraEnabled(cacheable=false)
    public static String fetchTopNavigationContent() {
        try {
            String url = 'https://www.internetsociety.org';

            HttpRequest req = new HttpRequest();
            req.setEndpoint(url);
            req.setMethod('GET');
            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                String body = res.getBody();
                String headContent = extractHeadContent(body);
                String headerContent = extractHeaderContent(body);

                return JSON.serialize(new Map<String, String>{
                    'head' => headContent,
                    'header' => headerContent
                });
            } else {
                System.debug('HTTP request failed with status code: ' + res.getStatusCode());
                throw new CustomException('Failed to retrieve content from the website.');
            }
        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage());
            throw new CustomException('Error fetching top navigation content: ' + e.getMessage());
        }
    }

    private static String extractHeadContent(String html) {
        Pattern p = Pattern.compile('<head[^>]*>([\\s\\S]*?)</head>');
        Matcher m = p.matcher(html);
        if (m.find()) {
            return m.group(1);
        }
        return '';
    }

    public static String extractHeaderContent(String html) {
        Pattern p = Pattern.compile('<header[^>]*>([\\s\\S]*?)</header>');
        Matcher m = p.matcher(html);
        if (m.find()) {
            String headerContent = m.group(1);

            headerContent = headerContent.replaceAll(
                '<svg[^>]*class="[^"]*icon-search navSearch[^"]*"[^>]*>[\\s\\S]*?</svg>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<div[^>]*class="[^"]*language-switcher[^"]*"[^>]*>[\\s\\S]*?</div>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '"/"',
                '"https://www.internetsociety.org/"'
            );
            headerContent = headerContent.replaceAll(
                '<span[^>]*class="[^"]*language-type[^"]*language-selected[^"]*"[^>]*>[\\s\\S]*?</span>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<div[^>]*class="[^"]*controls[^"]*"[^>]*>[\\s\\S]*?</div>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<button[^>]*class="[^"]*gsc-search-button[^"]*"[^>]*>[\\s\\S]*?</button>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<mark[^>]*class="[^"]*hamburger[^"]*"[^>]*/?>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<div[^>]*class="[^"]*slds-icon[^"]*"[^>]*>[\\s\\S]*?</div>',
                ''
            );
            headerContent = headerContent.replaceAll(
                '<a([^>]+)href="/([^"]*)"',
                '<a$1href="https://www.internetsociety.org/$2"'
            );

            // Handle static resource for SVG logo
            String svgContent;
            if (Test.isRunningTest()) {
                // Return dummy SVG during test
                svgContent = '<svg class="logo">Mock Logo</svg>';
            } else {
                StaticResource logoResource = [SELECT Body FROM StaticResource WHERE Name = 'isoc_logo_svg' LIMIT 1];
                svgContent = logoResource.Body.toString();
            }

            headerContent = headerContent.replaceAll(
                '<svg[^>]*class=\"logo\"[^>]*>[\\s\\S]*?</svg>',
                svgContent
            );

            headerContent = headerContent.replaceAll(
                'sub-menu-wrapper',
                'sub-menu-wrapper closedSubnav'
            );

            headerContent = headerContent.replaceAll(
                '<i class="arrow right"',
                '<i class="arrow right" onclick="this.closest(\'.sub-menu-wrapper\').classList.toggle(\'closedSubnav\')"'
            );

            return headerContent;
        }
        return '';
    }

    public class CustomException extends Exception {}
}