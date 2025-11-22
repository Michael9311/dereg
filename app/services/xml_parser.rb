require "nokogiri"

class XmlParser
  attr_reader :doc, :snapshot_date

  def initialize(xml_content, snapshot_date:)
    @doc = Nokogiri::XML(xml_content)
    @snapshot_date = snapshot_date
  end

  def parse
    {
      title: parse_title,
      chapters: parse_chapters
    }
  end

  private

  def parse_title
    title_node = @doc.at_xpath("//DIV1[@TYPE='TITLE']")
    return nil unless title_node

    {
      number: title_node["N"],
      name: extract_head(title_node)
    }
  end

  def parse_chapters
    @doc.xpath("//DIV3[@TYPE='CHAPTER']").map do |chapter_node|
      {
        number: chapter_node["N"],
        name: extract_head(chapter_node),
        parts: parse_parts(chapter_node)
      }
    end
  end

  def parse_parts(chapter_node)
    chapter_node.xpath(".//DIV5[@TYPE='PART']").map do |part_node|
      {
        number: part_node["N"],
        name: extract_head(part_node),
        sections: parse_sections(part_node),
        appendixes: parse_appendixes(part_node)
      }
    end
  end

  def parse_sections(part_node)
    part_node.xpath(".//DIV8[@TYPE='SECTION']").map do |section_node|
      {
        number: extract_section_number(section_node),
        identifier: extract_section_identifier(section_node),
        subject: extract_head(section_node),
        content: extract_content(section_node)
      }
    end
  end

  def parse_appendixes(part_node)
    part_node.xpath(".//DIV9[@TYPE='APPENDIX']").map do |appendix_node|
      {
        letter: extract_appendix_letter(appendix_node),
        name: extract_head(appendix_node),
        content: extract_content(appendix_node)
      }
    end
  end

  def extract_head(node)
    head = node.at_xpath("./HEAD")
    head&.text&.strip
  end

  def extract_section_number(section_node)
    # Extract from N attribute or HEAD
    number = section_node["N"]
    return number if number.present?

    # Fall back to parsing from HEAD (e.g., "§ 1.1 ...")
    head = extract_head(section_node)
    return nil unless head

    # Match pattern like "§ 1.1" or "§1.1"
    match = head.match(/§\s*(\d+\.\d+)/)
    match ? match[1] : nil
  end

  def extract_section_identifier(section_node)
    head = extract_head(section_node)
    return nil unless head

    # Extract just the "§ 1.1" part
    match = head.match(/(§\s*\d+\.\d+)/)
    match ? match[1].gsub(/\s+/, " ").strip : nil
  end

  def extract_appendix_letter(appendix_node)
    # Extract from N attribute or HEAD
    letter = appendix_node["N"]
    return letter if letter.present?

    # Fall back to parsing from HEAD (e.g., "APPENDIX A TO PART 1")
    head = extract_head(appendix_node)
    return nil unless head

    match = head.match(/APPENDIX\s+([A-Z]+)/i)
    match ? match[1] : nil
  end

  def extract_content(node)
    # Get all paragraph nodes and concatenate
    paragraphs = node.xpath(".//P")
    return nil if paragraphs.empty?

    paragraphs.map { |p| p.text.strip }.join("\n\n")
  end
end
